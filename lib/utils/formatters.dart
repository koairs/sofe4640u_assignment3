/// Formats a cost as dollars with two decimals, e.g. 4.5 -> "$4.50".
String formatCost(double cost) => '\$${cost.toStringAsFixed(2)}';

/// Formats a date as yyyy-MM-dd, e.g. 2026-12-01.
/// This is also the format saved in the database, so sorting the text sorts by date.
String formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Converts dollars to whole cents so money comparisons aren't thrown off
/// by decimal rounding (e.g. 0.1 + 0.2 != 0.3 in floating point).
int toCents(double amount) => (amount * 100).round();