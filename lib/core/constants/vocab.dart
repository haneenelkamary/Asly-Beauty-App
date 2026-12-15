/// Fixed vocabularies used by forms, filters and the routine engine.
/// The keys are stored in the database; the visible (English / Arabic) labels live in the localization files
/// under the keys `skin_<key>`, `concern_<key>`, `step_<key>`, `cat_<key>`, `level_<key>` and `habit_<key>`.
class Vocab {
  Vocab._();

  static const skinTypes = ['oily', 'dry', 'combination', 'normal', 'sensitive'];
  static const sensitivityLevels = ['low', 'medium', 'high'];
  static const concerns = [
    'acne',
    'dark_spots',
    'uneven_tone',
    'dryness',
    'excess_oil',
    'redness',
    'dullness',
    'fine_lines',
    'enlarged_pores',
    'barrier_support',
  ];
  static const habits = ['cleanse_am', 'cleanse_pm', 'moisturize', 'sunscreen', 'exfoliate', 'serum'];
  static const routineSizes = ['basic', 'full'];

  static const periods = ['am', 'pm'];
  static const stepTypes = ['cleanser', 'treatment', 'moisturizer', 'sunscreen'];

  /// Built-in product categories. Admins can add more custom categories (stored in the database).
  static const categories = ['cleanser', 'toner', 'serum', 'treatment', 'moisturizer', 'sunscreen', 'mask', 'other'];

  /// Words used to search Open Beauty Facts when a category chip is selected.
  static const categorySearchTerms = {
    'cleanser': 'cleanser',
    'toner': 'toner',
    'serum': 'serum',
    'treatment': 'treatment',
    'moisturizer': 'moisturizer',
    'sunscreen': 'sunscreen',
    'mask': 'face mask',
  };

  /// Which routine step a product category belongs to (null = not part of the generated routine).
  static String? stepForCategory(String category) {
    switch (category) {
      case 'cleanser':
        return 'cleanser';
      case 'serum':
      case 'treatment':
        return 'treatment';
      case 'moisturizer':
        return 'moisturizer';
      case 'sunscreen':
        return 'sunscreen';
    }
    return null;
  }

  /// Guesses a built-in category from free text such as "Cosmetics, Face care, Moisturizers".
  static String classifyCategory(String? text) {
    final t = (text ?? '').toLowerCase();
    if (t.isEmpty) return 'other';
    bool has(List<String> words) => words.any(t.contains);
    if (has(['sunscreen', 'sun cream', 'sunblock', 'sun care', 'spf', 'solaire', 'sun protection'])) return 'sunscreen';
    if (has(['cleanser', 'face wash', 'cleansing', 'micellar', 'makeup remover', 'make-up remover'])) return 'cleanser';
    if (has(['toner', 'tonic', 'tonique'])) return 'toner';
    if (has(['serum', 'sérum', 'ampoule'])) return 'serum';
    if (has(['mask', 'masque'])) return 'mask';
    if (has(['exfoliat', 'peel', 'treatment', 'acne'])) return 'treatment';
    if (has(['moisturi', 'cream', 'crème', 'creme', 'lotion', 'face care'])) return 'moisturizer';
    return 'other';
  }
}
