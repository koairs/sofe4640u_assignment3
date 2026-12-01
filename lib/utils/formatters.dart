/// Formats a cost as dollars with two decimals, e.g. 4.5 -> "$4.50".
String formatCost(double cost) => '\$${cost.toStringAsFixed(2)}';