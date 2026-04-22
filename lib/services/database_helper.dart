// services/database_helper.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/order_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('orders.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2, // Increased version for new tables
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Orders table
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        qty INTEGER NOT NULL,
        price REAL NOT NULL,
        size TEXT NOT NULL,
        table_no TEXT NOT NULL,
        hall TEXT NOT NULL,
        created_at TEXT NOT NULL,
        comment TEXT DEFAULT ''
      )
    ''');

    // Food items table
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Serving rules table
    await db.execute('''
      CREATE TABLE serving_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_name TEXT NOT NULL,
        serving_size TEXT NOT NULL,
        price REAL NOT NULL,
        UNIQUE(food_name, serving_size)
      )
    ''');

    // Sync metadata table to track last sync
    await db.execute('''
      CREATE TABLE sync_metadata (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        last_food_sync TEXT,
        last_serving_sync TEXT
      )
    ''');

    // Insert initial sync metadata
    await db.insert('sync_metadata', {
      'id': 1,
      'last_food_sync': null,
      'last_serving_sync': null,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Create new tables for version 2
      await db.execute('''
        CREATE TABLE IF NOT EXISTS food_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          code TEXT NOT NULL UNIQUE,
          name TEXT NOT NULL,
          price REAL NOT NULL,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS serving_rules (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          food_name TEXT NOT NULL,
          serving_size TEXT NOT NULL,
          price REAL NOT NULL,
          UNIQUE(food_name, serving_size)
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_metadata (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          last_food_sync TEXT,
          last_serving_sync TEXT
        )
      ''');

      await db.insert('sync_metadata', {
        'id': 1,
        'last_food_sync': null,
        'last_serving_sync': null,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  // ==================== FOOD ITEMS OPERATIONS ====================

  /// Insert or update food items in bulk
  Future<void> syncFoodItems(List<FoodItem> foods) async {
    final db = await database;
    final batch = db.batch();

    for (var food in foods) {
      batch.insert(
        'food_items',
        {
          'code': food.code,
          'name': food.name,
          'price': food.price,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);

    // Update sync timestamp
    await db.update(
      'sync_metadata',
      {'last_food_sync': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  /// Get all food items from local database
  Future<List<FoodItem>> getAllFoodItems() async {
    final db = await database;
    final result = await db.query('food_items', orderBy: 'name ASC');
    return result.map((map) => FoodItem.fromMap(map)).toList();
  }

  /// Get food item by code
  Future<FoodItem?> getFoodByCode(String code) async {
    final db = await database;
    final result = await db.query(
      'food_items',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return FoodItem.fromMap(result.first);
  }

  /// Check if food items exist in database
  Future<bool> hasFoodItems() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM food_items');
    final count = Sqflite.firstIntValue(result) ?? 0;
    return count > 0;
  }

  // ==================== SERVING RULES OPERATIONS ====================

  /// Insert or update serving rules in bulk
  Future<void> syncServingRules(Map<String, Map<String, double>> servingMap) async {
    final db = await database;
    final batch = db.batch();

    // Clear existing serving rules
    batch.delete('serving_rules');

    // Insert new serving rules
    servingMap.forEach((foodName, sizes) {
      sizes.forEach((size, price) {
        batch.insert('serving_rules', {
          'food_name': foodName,
          'serving_size': size,
          'price': price,
        });
      });
    });

    await batch.commit(noResult: true);

    // Update sync timestamp
    await db.update(
      'sync_metadata',
      {'last_serving_sync': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  /// Get all serving rules from local database
  Future<Map<String, Map<String, double>>> getAllServingRules() async {
    final db = await database;
    final result = await db.query('serving_rules');

    final Map<String, Map<String, double>> servingMap = {};

    for (var row in result) {
      final foodName = row['food_name'] as String;
      final servingSize = row['serving_size'] as String;
      final price = (row['price'] as num).toDouble();

      if (!servingMap.containsKey(foodName)) {
        servingMap[foodName] = {};
      }
      servingMap[foodName]![servingSize] = price;
    }

    return servingMap;
  }

  /// Get serving rules for a specific food item
  Future<Map<String, double>?> getServingRulesForFood(String foodName) async {
    final db = await database;
    final result = await db.query(
      'serving_rules',
      where: 'food_name = ?',
      whereArgs: [foodName],
    );

    if (result.isEmpty) return null;

    final Map<String, double> sizes = {};
    for (var row in result) {
      final servingSize = row['serving_size'] as String;
      final price = (row['price'] as num).toDouble();
      sizes[servingSize] = price;
    }

    return sizes;
  }

  /// Check if serving rules exist in database
  Future<bool> hasServingRules() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM serving_rules');
    final count = Sqflite.firstIntValue(result) ?? 0;
    return count > 0;
  }

  // ==================== SYNC METADATA OPERATIONS ====================

  /// Get last sync timestamps
  Future<Map<String, String?>> getSyncMetadata() async {
    final db = await database;
    final result = await db.query('sync_metadata', where: 'id = ?', whereArgs: [1]);

    if (result.isEmpty) {
      return {'last_food_sync': null, 'last_serving_sync': null};
    }

    return {
      'last_food_sync': result.first['last_food_sync'] as String?,
      'last_serving_sync': result.first['last_serving_sync'] as String?,
    };
  }

  // ==================== ORDER OPERATIONS (Existing) ====================

  /// Insert order
  Future<int> insertOrder(OrderItem order) async {
    final db = await database;
    return await db.insert('orders', order.toMap());
  }

  /// Get all orders
  Future<List<OrderItem>> getAllOrders() async {
    final db = await database;
    final result = await db.query(
      'orders',
      orderBy: 'id DESC',
    );

    return result.map((map) => OrderItem.fromMap(map)).toList();
  }

  /// Update order quantity
  Future<int> updateOrderQty(int id, int newQty) async {
    final db = await database;
    return await db.update(
      'orders',
      {'qty': newQty},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update order comment
  Future<int> updateOrderComment(int id, String comment) async {
    final db = await database;
    return await db.update(
      'orders',
      {'comment': comment},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete order
  Future<int> deleteOrder(int id) async {
    final db = await database;
    return await db.delete(
      'orders',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete all orders
  Future<int> deleteAllOrders() async {
    final db = await database;
    return await db.delete('orders');
  }

  /// Get orders by table number
  Future<List<OrderItem>> getOrdersByTable(String tableNo) async {
    final db = await database;
    final result = await db.query(
      'orders',
      where: 'table_no = ?',
      whereArgs: [tableNo],
      orderBy: 'id DESC',
    );

    return result.map((map) => OrderItem.fromMap(map)).toList();
  }

  // ==================== UTILITY OPERATIONS ====================

  /// Clear all data (for testing/reset)
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('orders');
    await db.delete('food_items');
    await db.delete('serving_rules');
    await db.update(
      'sync_metadata',
      {'last_food_sync': null, 'last_serving_sync': null},
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  /// Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}