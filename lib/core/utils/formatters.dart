/// Formats a price without trailing zeros: 12 -> "12", 12.5 -> "12.50".
String formatPrice(double price, String currency) {
  final text = price == price.roundToDouble() ? price.toStringAsFixed(0) : price.toStringAsFixed(2);
  return currency.isEmpty ? text : '$text $currency';
}

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime date) => '${date.year}-${two(date.month)}-${two(date.day)}';

/// Splits "a, b\nc" into trimmed, non-empty items (used by the comma/line separated admin fields).
List<String> splitItems(String text) => [
  for (final part in text.split(RegExp(r'[,\n;،]')))
    if (part.trim().isNotEmpty) part.trim(),
];

/// Splits text into its non-empty lines (used by the one-item-per-line admin fields).
List<String> splitLines(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];
