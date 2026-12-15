import '../core/utils/json_utils.dart';

class JournalEntry {
  static const observationKeys = ['clear', 'glowing', 'hydrated', 'dry', 'oily', 'breakouts', 'redness', 'irritation'];

  final String id;
  final int date; // millisecondsSinceEpoch of the day the entry is about
  final String title;
  final String notes;
  final List<String> observations;
  final int rating; // overall skin feeling, 1 (bad) .. 5 (great)
  final int createdAt;
  final int updatedAt;

  const JournalEntry({
    required this.id,
    required this.date,
    required this.title,
    this.notes = '',
    this.observations = const [],
    this.rating = 3,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: asString(json['id']) ?? '',
    date: asInt(json['date']) ?? 0,
    title: asString(json['title']) ?? '',
    notes: asString(json['notes']) ?? '',
    observations: asStringList(json['observations']),
    rating: (asInt(json['rating']) ?? 3).clamp(1, 5),
    createdAt: asInt(json['createdAt']) ?? 0,
    updatedAt: asInt(json['updatedAt']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'title': title,
    'notes': notes,
    'observations': observations,
    'rating': rating,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  DateTime get day => DateTime.fromMillisecondsSinceEpoch(date);
}
