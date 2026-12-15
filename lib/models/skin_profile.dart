import '../core/utils/json_utils.dart';

/// The answers of the skin questionnaire. Saved locally and editable later.
class SkinProfile {
  final String skinType;
  final String sensitivity;
  final List<String> concerns;
  final List<String> habits;
  final List<String> avoidTerms;
  final bool fragranceFree;
  final String routineSize;
  final int updatedAt;

  const SkinProfile({
    required this.skinType,
    required this.sensitivity,
    this.concerns = const [],
    this.habits = const [],
    this.avoidTerms = const [],
    this.fragranceFree = false,
    this.routineSize = 'basic',
    this.updatedAt = 0,
  });

  factory SkinProfile.fromJson(Map<String, dynamic> json) => SkinProfile(
    skinType: asString(json['skinType']) ?? 'normal',
    sensitivity: asString(json['sensitivity']) ?? 'low',
    concerns: asStringList(json['concerns']),
    habits: asStringList(json['habits']),
    avoidTerms: asStringList(json['avoidTerms']),
    fragranceFree: asBool(json['fragranceFree']),
    routineSize: asString(json['routineSize']) ?? 'basic',
    updatedAt: asInt(json['updatedAt']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'skinType': skinType,
    'sensitivity': sensitivity,
    'concerns': concerns,
    'habits': habits,
    'avoidTerms': avoidTerms,
    'fragranceFree': fragranceFree,
    'routineSize': routineSize,
    'updatedAt': updatedAt,
  };
}
