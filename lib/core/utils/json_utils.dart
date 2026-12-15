/// Small helpers used by every `fromJson`. Data from the network can be missing, null or have the wrong type,
/// so nothing is cast directly: each helper returns null (or an empty list) instead of throwing.
String? asString(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

int? asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool asBool(Object? value, {bool fallback = false}) => value is bool ? value : fallback;

List<String> asStringList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item != null && item.toString().trim().isNotEmpty) item.toString().trim(),
  ];
}

/// Like [asStringList] but keeps "not set" (null) different from "set to empty".
List<String>? asStringListOrNull(Object? value) => value is List ? asStringList(value) : null;

Map<String, dynamic> asMap(Object? value) {
  if (value is Map) return value.map((key, v) => MapEntry(key.toString(), v));
  return const {};
}

/// Keeps only http(s) links and upgrades http to https (browsers block mixed content).
String? cleanUrl(Object? value) {
  final text = asString(value);
  if (text == null) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasAuthority) return null;
  if (uri.scheme == 'https') return text;
  if (uri.scheme == 'http') return uri.replace(scheme: 'https').toString();
  return null;
}

/// Splits an INCI text ("Aqua, Glycerin, Parfum (Fragrance)") on commas that are not inside brackets.
List<String> parseIngredientText(String? text) {
  if (text == null || text.trim().isEmpty) return const [];
  final result = <String>[];
  final buffer = StringBuffer();
  var depth = 0;
  void flush() {
    final item = buffer.toString().replaceAll('_', '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (item.isNotEmpty) result.add(item);
    buffer.clear();
  }

  for (final char in text.runes.map(String.fromCharCode)) {
    if (char == '(' || char == '[') depth++;
    if ((char == ')' || char == ']') && depth > 0) depth--;
    if ((char == ',' || char == ';') && depth == 0) {
      flush();
    } else {
      buffer.write(char);
    }
  }
  flush();
  return result;
}
