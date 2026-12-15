import '../models/catalog_product.dart';
import '../models/ingredient.dart';
import '../models/routine.dart';
import '../models/skin_profile.dart';

/// The rule-based routine builder. No machine learning and no medical claims: it only follows the general
/// conventions below and always tells the user where a product could not be checked.
///
///  - A product is used only if its category maps to a step AND it has a recorded skin type or concern.
///  - Products with an ingredient the user wants to avoid are excluded (also when there is no ingredient list).
///  - Retinoids are placed in the evening only; AHA/BHA also go in the evening.
///  - A retinoid is never combined with an AHA/BHA or benzoyl peroxide, and at most one AHA/BHA is used.
///  - Sunscreen is only used in the morning.
///  - One product per step type per period; fragrance / denatured alcohol rank lower for sensitive or dry skin.
class RoutineEngine {
  RoutineEngine._();

  static const activeClasses = ['retinoid', 'aha', 'bha', 'benzoyl_peroxide'];

  /// Which active / irritant classes the ingredient list of [product] contains, using the ingredient library.
  static Set<String> classesOf(CatalogProduct product, List<Ingredient> library) {
    final result = <String>{};
    for (final entry in library) {
      final cls = entry.activeClass ?? entry.irritantClass;
      if (cls == null) continue;
      if (product.ingredients.any(entry.matches)) result.add(cls);
    }
    return result;
  }

  /// True when an ingredient of [product] contains one of the words to avoid (deliberately over-cautious:
  /// "alcohol" also matches "Cetearyl Alcohol").
  static bool containsAvoided(CatalogProduct product, List<String> avoidTerms) {
    final terms = [for (final t in avoidTerms) t.toLowerCase().trim()].where((t) => t.isNotEmpty);
    return terms.any((term) => product.ingredients.any((i) => i.toLowerCase().contains(term)));
  }

  static int _score(CatalogProduct p, SkinProfile profile, Set<String> classes) {
    var score = 0;
    if (p.skinTypes.contains(profile.skinType)) score += 3;
    for (final c in profile.concerns) {
      if (p.concerns.contains(c)) score += 2;
    }
    final irritated = profile.sensitivity == 'high' || profile.skinType == 'sensitive' || profile.skinType == 'dry';
    if (irritated) {
      score -= 2 * classes.where((c) => c == 'fragrance' || c == 'denatured_alcohol').length;
    }
    return score;
  }

  static RoutineStep _step(String period, String type, CatalogProduct? product, int index) => RoutineStep(
    id: 'step-${DateTime.now().microsecondsSinceEpoch}-$index',
    period: period,
    stepType: type,
    productKey: product?.key,
  );

  /// Builds a suggested routine (steps + notes) from the questionnaire answers and the known products.
  static ({List<RoutineStep> steps, List<RoutineNote> notes}) generate({
    required SkinProfile profile,
    required List<CatalogProduct> products,
    required List<Ingredient> library,
  }) {
    final notes = <RoutineNote>[];
    final candidates = <String, List<({CatalogProduct product, Set<String> classes, int score})>>{};

    for (final p in products) {
      final step = p.routineStep;
      if (step == null || p.hidden) continue;
      if (p.skinTypes.isEmpty && p.concerns.isEmpty) continue; // nothing recorded, so no honest recommendation
      if (profile.avoidTerms.isNotEmpty && (p.ingredients.isEmpty || containsAvoided(p, profile.avoidTerms))) continue;
      final classes = classesOf(p, library);
      if (profile.fragranceFree && classes.contains('fragrance')) continue;
      final hasActive = classes.any(activeClasses.contains);
      if (step != 'treatment' && hasActive) continue; // actives are only used as treatments
      if (step == 'treatment' && p.ingredients.isEmpty) continue; // cannot check combinations
      candidates.putIfAbsent(step, () => []).add((product: p, classes: classes, score: _score(p, profile, classes)));
    }

    CatalogProduct? best(
      String step, {
      bool Function(Set<String> classes)? where,
      int minScore = -100,
      String? exclude,
    }) {
      final list =
          (candidates[step] ?? [])
              .where((c) => (where == null || where(c.classes)) && c.score >= minScore && c.product.key != exclude)
              .toList()
            ..sort((a, b) => b.score.compareTo(a.score));
      return list.isEmpty ? null : list.first.product;
    }

    final cleanser = best('cleanser');
    final moisturizer = best('moisturizer');
    final sunscreen = best('sunscreen');
    CatalogProduct? amTreatment;
    CatalogProduct? pmTreatment;
    if (profile.routineSize == 'full') {
      // Morning: only treatments without exfoliating acid / retinoid / benzoyl peroxide.
      amTreatment = best('treatment', where: (c) => !c.any(activeClasses.contains), minScore: 1);
      // Evening: the best-matching treatment (an active is fine here). Only one is chosen, so the
      // retinoid + acid and retinoid + benzoyl peroxide conflicts cannot happen.
      pmTreatment = best('treatment', minScore: 1, exclude: amTreatment?.key);
    }

    var n = 0;
    final steps = <RoutineStep>[
      _step('am', 'cleanser', cleanser, n++),
      if (profile.routineSize == 'full') _step('am', 'treatment', amTreatment, n++),
      _step('am', 'moisturizer', moisturizer, n++),
      _step('am', 'sunscreen', sunscreen, n++),
      _step('pm', 'cleanser', cleanser, n++),
      if (profile.routineSize == 'full') _step('pm', 'treatment', pmTreatment, n++),
      _step('pm', 'moisturizer', moisturizer, n++),
    ];

    notes.addAll(check(steps: steps, products: products, library: library));
    for (final s in steps) {
      if (s.productKey == null && !(s.period == 'am' && s.stepType == 'treatment' && amTreatment == null)) {
        notes.add(RoutineNote('missing_step', args: [s.period, s.stepType]));
      }
    }
    if (profile.sensitivity == 'high' || profile.skinType == 'sensitive') {
      notes.add(const RoutineNote('patch_test'));
    }
    notes.add(const RoutineNote('one_at_a_time'));
    notes.add(const RoutineNote('disclaimer'));
    return (steps: steps, notes: notes);
  }

  /// Checks a routine (also one edited by hand) and returns warnings. Used live in the routine editor.
  static List<RoutineNote> check({
    required List<RoutineStep> steps,
    required List<CatalogProduct> products,
    required List<Ingredient> library,
  }) {
    final byKey = {for (final p in products) p.key: p};
    final notes = <RoutineNote>[];
    final allClasses = <String>{};
    var acidProducts = 0;
    final seen = <String>{};

    for (final s in steps) {
      final p = s.productKey == null ? null : byKey[s.productKey];
      if (p == null) continue;
      final classes = classesOf(p, library);
      final isAcid = classes.contains('aha') || classes.contains('bha');
      if (seen.add(p.key)) {
        allClasses.addAll(classes);
        if (isAcid) acidProducts++;
      }
      if (s.period == 'am' && classes.contains('retinoid')) {
        notes.add(RoutineNote('retinoid_am', args: [p.name], warning: true));
      }
      if (s.period == 'am' && isAcid) notes.add(RoutineNote('acid_am', args: [p.name]));
      if (s.period == 'pm' && s.stepType == 'sunscreen') notes.add(RoutineNote('sunscreen_pm', args: [p.name]));
      if (p.ingredients.isEmpty && s.stepType != 'treatment') {
        notes.add(RoutineNote('unchecked', args: [p.name]));
      }
    }

    final hasAcid = allClasses.contains('aha') || allClasses.contains('bha');
    if (allClasses.contains('retinoid') && hasAcid) {
  notes.add(const RoutineNote('conflict_retinoid_acid', warning: true));
}
    if (allClasses.contains('retinoid') && allClasses.contains('benzoyl_peroxide')) {
      notes.add(const RoutineNote('conflict_retinoid_bpo', warning: true));
    }
    if (acidProducts > 1) notes.add(const RoutineNote('multiple_acids', warning: true));

    final usesActive = allClasses.any(const ['retinoid', 'aha', 'bha'].contains);
    if (usesActive) {
      final hasSunscreen = steps.any((s) => s.stepType == 'sunscreen' && s.productKey != null);
      notes.add(RoutineNote(hasSunscreen ? 'sun_protection' : 'sun_protection_missing'));
    }
    return notes;
  }
}
