import 'dart:convert';

/// A saved order plan for one date, mapped to one row of the order_plans table.
class OrderPlan {
  final int? id; // null until the plan is inserted into the database
  final String date; // stored as yyyy-MM-dd
  final double targetCost;
  final List<int> itemIds; // ids of the selected food items

  const OrderPlan({
    this.id,
    required this.date,
    required this.targetCost,
    required this.itemIds,
  });

  /// Builds an OrderPlan from a database row.
  /// item_ids is stored as JSON text, e.g. "[1,4,9]", so it is decoded here.
  factory OrderPlan.fromMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['item_ids'] as String) as List;
    return OrderPlan(
      id: map['id'] as int?,
      date: map['date'] as String,
      targetCost: (map['target_cost'] as num).toDouble(),
      itemIds: decoded.map((e) => e as int).toList(),
    );
  }

  /// Converts this plan into a map for inserting or updating a row.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'target_cost': targetCost,
      'item_ids': jsonEncode(itemIds),
    };
  }
}