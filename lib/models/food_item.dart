/// A menu item and its cost, mapped to one row of the food_items table.
class FoodItem {
  final int? id; // null until the item is inserted into the database
  final String name;
  final double cost;

  const FoodItem({this.id, required this.name, required this.cost});

  /// Builds a FoodItem from a database row.
  factory FoodItem.fromMap(Map<String, Object?> map) {
    return FoodItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      cost: (map['cost'] as num).toDouble(),
    );
  }

  /// Converts this item into a map for inserting or updating a row.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'cost': cost,
    };
  }
}