import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/order_plan.dart';
import 'package:flutter/foundation.dart';

import '../models/food_item.dart';

/// Singleton that owns the SQLite database: opens it, creates the tables
/// and seeds the menu on first install, and runs all queries.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _databaseName = 'red_lobster_orders.db';
  static const _databaseVersion = 1;

  static const tableFoodItems = 'food_items';
  static const tableOrderPlans = 'order_plans';

  Database? _database;

  /// Bumped whenever an order plan is added, changed or deleted,
  /// so screens that show plans know to reload.
  final ValueNotifier<int> plansChanged = ValueNotifier(0);

  /// Bumped whenever a food item is added, changed or deleted,
  /// so screens that show the menu know to reload.
  final ValueNotifier<int> foodItemsChanged = ValueNotifier(0);

  /// Returns the open database, opening (and creating) it on first use.
  Future<Database> get database async {
    _database ??= await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final dbPath = join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  /// Runs once, when the database file is first created after install:
  /// creates both tables and seeds the menu.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableFoodItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        cost REAL NOT NULL
      )
    ''');

    // One order plan per date; item_ids holds the selected item ids as JSON.
    await db.execute('''
      CREATE TABLE $tableOrderPlans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        target_cost REAL NOT NULL,
        item_ids TEXT NOT NULL
      )
    ''');

    await _seedFoodItems(db);
  }

  /// Inserts the starting menu in a single batch.
  Future<void> _seedFoodItems(Database db) async {
    const seedItems = [
      FoodItem(name: 'Cheddar Biscuits (6 pc)', cost: 4.99),
      FoodItem(name: 'Shrimp Cocktail', cost: 11.99),
      FoodItem(name: 'Lobster Bisque', cost: 8.99),
      FoodItem(name: 'New England Clam Chowder', cost: 7.49),
      FoodItem(name: 'Crispy Calamari', cost: 13.49),
      FoodItem(name: 'Mozzarella Sticks', cost: 9.99),
      FoodItem(name: 'Caesar Salad', cost: 6.99),
      FoodItem(name: 'Garlic Shrimp Scampi', cost: 19.99),
      FoodItem(name: 'Fried Shrimp Platter', cost: 18.99),
      FoodItem(name: 'Grilled Salmon', cost: 24.99),
      FoodItem(name: 'Lobster Tail Dinner', cost: 34.99),
      FoodItem(name: 'Snow Crab Legs', cost: 32.99),
      FoodItem(name: 'Fish and Chips', cost: 17.49),
      FoodItem(name: 'Lobster Roll', cost: 21.99),
      FoodItem(name: 'Shrimp Linguine Alfredo', cost: 20.99),
      FoodItem(name: 'Coconut Shrimp Bites', cost: 12.99),
      FoodItem(name: 'Seafood Feast Platter', cost: 39.99),
      FoodItem(name: 'Grilled Chicken', cost: 16.99),
      FoodItem(name: 'Sirloin Steak', cost: 25.99),
      FoodItem(name: 'Mashed Potatoes', cost: 3.99),
      FoodItem(name: 'Coleslaw', cost: 2.99),
      FoodItem(name: 'Chocolate Lava Cake', cost: 9.49),
      FoodItem(name: 'Key Lime Pie', cost: 7.99),
      FoodItem(name: 'Fresh Lemonade', cost: 3.49),
    ];

    final batch = db.batch();
    for (final item in seedItems) {
      batch.insert(tableFoodItems, item.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Returns every food item, in the order they were added.
  Future<List<FoodItem>> getAllFoodItems() async {
    final db = await database;
    final rows = await db.query(tableFoodItems, orderBy: 'id ASC');
    return rows.map(FoodItem.fromMap).toList();
  }
  /// Saves a new order plan and returns its new id.
  /// Saves a new order plan and returns its new id.
  Future<int> insertOrderPlan(OrderPlan plan) async {
    final db = await database;
    final id = await db.insert(tableOrderPlans, plan.toMap());
    plansChanged.value++;
    return id;
  }

  /// Overwrites an existing order plan (matched by id).
  Future<int> updateOrderPlan(OrderPlan plan) async {
    final db = await database;
    final count = await db.update(
      tableOrderPlans,
      plan.toMap(),
      where: 'id = ?',
      whereArgs: [plan.id],
    );
    plansChanged.value++;
    return count;
  }

  /// Returns every order plan, newest date first.
  /// Dates are stored as yyyy-MM-dd text, so sorting the text sorts by date.
  Future<List<OrderPlan>> getAllOrderPlans() async {
    final db = await database;
    final rows = await db.query(tableOrderPlans, orderBy: 'date DESC');
    return rows.map(OrderPlan.fromMap).toList();
  }
  /// Returns the order plan for a date (yyyy-MM-dd), or null if there is none.
  Future<OrderPlan?> getOrderPlanByDate(String date) async {
    final db = await database;
    final rows = await db.query(
      tableOrderPlans,
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    return rows.isEmpty ? null : OrderPlan.fromMap(rows.first);
  }
  /// Adds a new food item and returns its new id.
  Future<int> insertFoodItem(FoodItem item) async {
    final db = await database;
    final id = await db.insert(tableFoodItems, item.toMap());
    foodItemsChanged.value++;
    return id;
  }

  /// Updates an existing food item (matched by id).
  Future<int> updateFoodItem(FoodItem item) async {
    final db = await database;
    final count = await db.update(
      tableFoodItems,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    foodItemsChanged.value++;
    return count;
  }

  /// Deletes a food item by id.
  Future<int> deleteFoodItem(int id) async {
    final db = await database;
    final count =
    await db.delete(tableFoodItems, where: 'id = ?', whereArgs: [id]);
    foodItemsChanged.value++;
    return count;
  }

  /// Deletes an order plan by id.
  Future<int> deleteOrderPlan(int id) async {
    final db = await database;
    final count =
    await db.delete(tableOrderPlans, where: 'id = ?', whereArgs: [id]);
    plansChanged.value++;
    return count;
  }
}