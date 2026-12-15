import '../core/utils/json_utils.dart';

/// One step of a routine: a step type in the morning or evening, optionally with a product.
class RoutineStep {
  final String id;
  final String period; // am | pm
  final String stepType; // cleanser | treatment | moisturizer | sunscreen
  final String? productKey;
  final String? note;

  const RoutineStep({required this.id, required this.period, required this.stepType, this.productKey, this.note});

  factory RoutineStep.fromJson(Map<String, dynamic> json) => RoutineStep(
    id: asString(json['id']) ?? '',
    period: asString(json['period']) ?? 'am',
    stepType: asString(json['stepType']) ?? 'cleanser',
    productKey: asString(json['productKey']),
    note: asString(json['note']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'period': period,
    'stepType': stepType,
    'productKey': productKey,
    'note': note,
  };

  RoutineStep copyWith({
    String? stepType,
    String? productKey,
    bool clearProduct = false,
    String? note,
    bool clearNote = false,
  }) => RoutineStep(
    id: id,
    period: period,
    stepType: stepType ?? this.stepType,
    productKey: clearProduct ? null : (productKey ?? this.productKey),
    note: clearNote ? null : (note ?? this.note),
  );
}

/// A message produced by the routine rules. [code] selects a localized text (`note_<code>`),
/// [args] fill its `{0}`, `{1}` placeholders.
class RoutineNote {
  final String code;
  final List<String> args;
  final bool warning;

  const RoutineNote(this.code, {this.args = const [], this.warning = false});

  factory RoutineNote.fromJson(Map<String, dynamic> json) =>
      RoutineNote(asString(json['code']) ?? '', args: asStringList(json['args']), warning: asBool(json['warning']));

  Map<String, dynamic> toJson() => {'code': code, 'args': args, 'warning': warning};
}

class Routine {
  final String id;
  final String name;
  final List<RoutineStep> steps;
  final List<RoutineNote> notes;
  final bool generated;
  final int createdAt;
  final int updatedAt;

  const Routine({
    required this.id,
    required this.name,
    this.steps = const [],
    this.notes = const [],
    this.generated = false,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  factory Routine.fromJson(Map<String, dynamic> json) => Routine(
    id: asString(json['id']) ?? '',
    name: asString(json['name']) ?? '',
    steps: [
      if (json['steps'] is List)
        for (final s in json['steps'] as List)
          if (s is Map) RoutineStep.fromJson(asMap(s)),
    ],
    notes: [
      if (json['notes'] is List)
        for (final n in json['notes'] as List)
          if (n is Map) RoutineNote.fromJson(asMap(n)),
    ],
    generated: asBool(json['generated']),
    createdAt: asInt(json['createdAt']) ?? 0,
    updatedAt: asInt(json['updatedAt']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'steps': [for (final s in steps) s.toJson()],
    'notes': [for (final n in notes) n.toJson()],
    'generated': generated,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  List<RoutineStep> stepsFor(String period) => [
    for (final s in steps)
      if (s.period == period) s,
  ];

  Routine copyWith({String? name, List<RoutineStep>? steps, List<RoutineNote>? notes, int? updatedAt}) => Routine(
    id: id,
    name: name ?? this.name,
    steps: steps ?? this.steps,
    notes: notes ?? this.notes,
    generated: generated,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
