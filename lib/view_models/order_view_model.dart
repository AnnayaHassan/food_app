// view_models/order_view_model.dart

import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';

class OrderViewModel extends ChangeNotifier {
  // State variables
  List<OrderItem> _orderList = []; // This will show AGGREGATED items in UI
  List<FoodItem> _foodItems = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _selectedHall;
  String? _selectedFoodItem;
  String? _selectedServing;
  List<String> _dynamicServingOptions = [
    "Small",
    "Medium",
    "Large",
    "Half",
    "Full",
    "Plate"
  ];

  // Database helper instance
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // Constants
  final List<String> halls = [
    "Family Hall",
    "VIP Hall",
    "AC Hall",
    "Outdoor Area",
    "Roof Top",
  ];

  // Serving prices loaded from local database
  Map<String, Map<String, double>> servingPrices = {};

  // Getters
  List<OrderItem> get orderList => _orderList;
  List<FoodItem> get foodItems => _foodItems;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get selectedHall => _selectedHall;
  String? get selectedFoodItem => _selectedFoodItem;
  String? get selectedServing => _selectedServing;
  List<String> get dynamicServingOptions => _dynamicServingOptions;
  List<String> get foodDisplayList =>
      _foodItems.map((e) => e.displayName).toList();

  // Initialization
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await loadFromLocalDatabase();
    syncWithApi();
    await loadSavedOrders();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadFromLocalDatabase() async {
    try {
      final hasFoods = await _dbHelper.hasFoodItems();
      final hasServings = await _dbHelper.hasServingRules();

      if (hasFoods && hasServings) {
        _foodItems = await _dbHelper.getAllFoodItems();
        servingPrices = await _dbHelper.getAllServingRules();
        debugPrint('✅ Loaded ${_foodItems.length} food items from LOCAL DATABASE');
        debugPrint('✅ Loaded ${servingPrices.length} serving rules from LOCAL DATABASE');
        notifyListeners();
      } else {
        debugPrint('⚠️ No local data found, syncing with API...');
        await syncWithApi();
      }
    } catch (e) {
      debugPrint('❌ Error loading from local database: $e');
    }
  }

  Future<void> syncWithApi() async {
    try {
      debugPrint('🔄 Syncing with API...');

      final foodsList = await ApiService.getFoods();
      final servingMap = await ApiService.getServingRules();

      final apiLoadedFoods = foodsList.map((e) => FoodItem.fromMap(e)).toList();

      await _dbHelper.syncFoodItems(apiLoadedFoods);
      await _dbHelper.syncServingRules(servingMap);

      _foodItems = apiLoadedFoods;
      servingPrices = servingMap;

      debugPrint('✅ Synced ${_foodItems.length} food items with API');
      debugPrint('✅ Synced ${servingPrices.length} serving rules with API');

      final metadata = await _dbHelper.getSyncMetadata();
      debugPrint('📅 Last food sync: ${metadata['last_food_sync']}');
      debugPrint('📅 Last serving sync: ${metadata['last_serving_sync']}');

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error syncing with API: $e');
    }
  }

  Future<void> forceSync() async {
    _isLoading = true;
    notifyListeners();

    await syncWithApi();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadSavedOrders() async {
    try {
      final allOrders = await _dbHelper.getAllOrders();
      debugPrint('✅ Loaded ${allOrders.length} orders from LOCAL DATABASE');

      _orderList = _aggregateOrders(allOrders);
      debugPrint('📊 Aggregated to ${_orderList.length} unique items for display');

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error loading orders from database: $e');
      _orderList = [];
    }
  }

  List<OrderItem> _aggregateOrders(List<OrderItem> orders) {
    final Map<String, OrderItem> aggregated = {};

    for (var order in orders) {
      final key = '${order.code}_${order.name}_${order.size}_${order.tableNo}_${order.hall}';

      if (aggregated.containsKey(key)) {
        final existing = aggregated[key]!;
        aggregated[key] = existing.copyWith(
          qty: existing.qty + order.qty,
          comment: order.comment.isNotEmpty ? order.comment : existing.comment,
        );
      } else {
        aggregated[key] = order;
      }
    }

    return aggregated.values.toList();
  }

  void selectHall(String? hall) {
    _selectedHall = hall;
    notifyListeners();
  }

  void selectServing(String serving) {
    _selectedServing = serving;
    notifyListeners();
  }

  void selectFoodItem(String displayName) {
    final parts = displayName.split(" - ");
    if (parts.length < 2) return;
    final code = parts.first;
    final name = parts.last;
    updateFormWithFood(name, code);
  }

  void updateFormWithFood(String foodName, String foodCode) {
    _selectedFoodItem = "$foodCode - $foodName";

    if (servingPrices.containsKey(foodName)) {
      _dynamicServingOptions = servingPrices[foodName]!.keys.toList();
      debugPrint('✅ Found serving options for $foodName: $_dynamicServingOptions');
    } else {
      _dynamicServingOptions = [
        "Small",
        "Medium",
        "Large",
        "Half",
        "Full",
        "Plate"
      ];
      debugPrint('⚠️ Using default serving options for $foodName');
    }

    _selectedServing =
    _dynamicServingOptions.isNotEmpty ? _dynamicServingOptions.first : null;
    notifyListeners();
  }

  FoodItem? searchByCode(String code) {
    if (code.isEmpty) return null;
    try {
      return _foodItems
          .firstWhere((food) => food.code.toUpperCase() == code.toUpperCase());
    } catch (e) {
      return null;
    }
  }

  /// Add order item to LOCAL DATABASE (Table and Hall are now optional)
  Future<bool> addOrderItem({
    required String code,
    required String tableNo,
    required String hall,
    required int qty,
  }) async {
    final food = searchByCode(code);
    if (food == null) {
      debugPrint('❌ Food not found for code: $code');
      return false;
    }

    if (_selectedFoodItem == null) {
      debugPrint('⚠️ selectedFoodItem is null, setting it now');
      updateFormWithFood(food.name, food.code);
    }

    if (_selectedServing == null || _selectedServing!.isEmpty) {
      debugPrint('❌ Serving not selected');
      return false;
    }

    // Get price from serving rules or use base price
    double finalPrice = 0;
    if (_selectedServing != null &&
        servingPrices.containsKey(food.name) &&
        servingPrices[food.name]!.containsKey(_selectedServing)) {
      finalPrice = servingPrices[food.name]![_selectedServing]!;
      debugPrint('✅ Using serving price: $finalPrice for ${food.name} - $_selectedServing');
    } else {
      finalPrice = food.price;
      debugPrint('⚠️ Using base price: $finalPrice for ${food.name}');
    }

    final newOrder = OrderItem(
      code: food.code,
      name: food.name,
      qty: qty,
      price: finalPrice,
      size: _selectedServing ?? "",
      tableNo: tableNo,
      hall: hall,
      createdAt: DateTime.now().toIso8601String(),
      comment: "",
    );

    try {
      // SAVE TO LOCAL DATABASE
      final id = await _dbHelper.insertOrder(newOrder);
      debugPrint('✅ NEW order saved to LOCAL DATABASE with ID: $id');

      // Check if matching item exists in UI using the SAME logic
      final existingIndex = _orderList.indexWhere((item) =>
      item.code == newOrder.code &&
          item.name == newOrder.name &&
          item.size == newOrder.size &&
          item.tableNo == newOrder.tableNo &&
          item.hall == newOrder.hall);

      debugPrint('🔍 Searching for existing item...');
      debugPrint(
          '   Looking for: ${newOrder.code} | ${newOrder.name} | ${newOrder.size} | ${newOrder.tableNo} | ${newOrder.hall}');
      debugPrint('   Found at index: $existingIndex');

      if (existingIndex != -1) {
        // Item exists - update quantity
        final existing = _orderList[existingIndex];
        _orderList[existingIndex] = existing.copyWith(
          qty: existing.qty + qty,
        );
        debugPrint(
            '📊 Updated existing UI item. New qty: ${_orderList[existingIndex].qty}');
      } else {
        // New item - add to UI list at beginning with the database ID
        final savedOrder = newOrder.copyWith(id: id);
        _orderList.insert(0, savedOrder);
        debugPrint(
            '✅ Added new item to UI list. Total items: ${_orderList.length}');
      }

      // Reset selection (but keep hall selected)
      _selectedFoodItem = null;
      _dynamicServingOptions = [
        "Small",
        "Medium",
        "Large",
        "Half",
        "Full",
        "Plate"
      ];
      _selectedServing = _dynamicServingOptions.first;

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Error saving order to LOCAL DATABASE: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> saveAllOrdersToServer() async {
    try {
      final allDatabaseOrders = await _dbHelper.getAllOrders();

      if (allDatabaseOrders.isEmpty) {
        return {
          'success': false,
          'message': 'No orders to save',
        };
      }

      _isSaving = true;
      notifyListeners();

      int successCount = 0;
      int failCount = 0;
      List<String> errors = [];

      debugPrint(
          '📤 Saving ${allDatabaseOrders.length} individual orders to server...');

      for (var order in allDatabaseOrders) {
        final orderData = {
          'code': order.code,
          'name': order.name,
          'qty': order.qty.toString(),
          'price': order.price.toString(),
          'size': order.size,
          'table_no': order.tableNo,
          'hall': order.hall,
          'comment': order.comment,
          'created_at': order.createdAt,
        };

        debugPrint('📤 Sending order to server: ${order.name} (Qty: ${order.qty})');

        final success = await ApiService.saveOrder(orderData);

        if (success) {
          successCount++;
          debugPrint('✅ Order saved to server: ${order.name}');
        } else {
          failCount++;
          errors.add(order.name);
          debugPrint('❌ Failed to save order: ${order.name}');
        }
      }

      _isSaving = false;
      notifyListeners();

      if (failCount == 0) {
        debugPrint('✅ All $successCount orders saved to server successfully');

        return {
          'success': true,
          'message': 'All $successCount orders saved successfully!',
          'successCount': successCount,
        };
      } else {
        debugPrint('⚠️ $successCount saved, $failCount failed');
        return {
          'success': false,
          'message': '$successCount saved, $failCount failed',
          'successCount': successCount,
          'failCount': failCount,
          'errors': errors,
        };
      }
    } catch (e) {
      _isSaving = false;
      notifyListeners();

      debugPrint('❌ Error saving orders to server: $e');
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Update order quantity in the LOCAL DATABASE and then the UI
  Future<void> updateOrderQuantity(int index, int newQty) async {
    if (index < 0 || index >= _orderList.length) {
      debugPrint('❌ Invalid index for quantity update: $index');
      return;
    }

    final uiItemToUpdate = _orderList[index];

    // If new quantity is 0 or less, treat it as a deletion.
    if (newQty <= 0) {
      await deleteOrderItem(index);
      return;
    }

    try {
      // 1. Find all individual database orders that match the aggregated UI item.
      final allOrders = await _dbHelper.getAllOrders();
      final matchingDbOrders = allOrders
          .where((order) =>
      order.code == uiItemToUpdate.code &&
          order.name == uiItemToUpdate.name &&
          order.size == uiItemToUpdate.size &&
          order.tableNo == uiItemToUpdate.tableNo &&
          order.hall == uiItemToUpdate.hall)
          .toList();

      debugPrint(
          '🔍 Found ${matchingDbOrders.length} matching DB entries for ${uiItemToUpdate.name}');

      // 2. Delete all of them. This clears the old quantities.
      for (var order in matchingDbOrders) {
        if (order.id != null) {
          await _dbHelper.deleteOrder(order.id!);
          debugPrint('🗑️ Deleted old DB entry with id: ${order.id}');
        }
      }

      // 3. Create a single new order with the updated quantity.
      final consolidatedOrder = uiItemToUpdate.copyWith(qty: newQty);

      // 4. Insert this new consolidated order into the database.
      final newId = await _dbHelper.insertOrder(consolidatedOrder);
      debugPrint(
          '✨ Inserted new consolidated DB entry with id: $newId and qty: $newQty');

      // 5. Finally, update the UI list with the correct quantity.
      _orderList[index] = uiItemToUpdate.copyWith(qty: newQty);

      // Tell the UI to rebuild with the new data.
      notifyListeners();

      debugPrint(
          '✅ Successfully updated quantity for ${uiItemToUpdate.name} to $newQty');
    } catch (e) {
      debugPrint('❌ Error updating quantity: $e');
    }
  }

  Future<void> deleteOrderItem(int index) async {
    if (index < 0 || index >= _orderList.length) {
      debugPrint('❌ Invalid index for deletion: $index');
      return;
    }

    final uiItemToDelete = _orderList[index];

    try {
      // Find and delete all matching records from the database
      final allOrders = await _dbHelper.getAllOrders();
      final matchingDbOrders = allOrders
          .where((order) =>
      order.code == uiItemToDelete.code &&
          order.name == uiItemToDelete.name &&
          order.size == uiItemToDelete.size &&
          order.tableNo == uiItemToDelete.tableNo &&
          order.hall == uiItemToDelete.hall)
          .toList();

      for (var order in matchingDbOrders) {
        if (order.id != null) {
          await _dbHelper.deleteOrder(order.id!);
          debugPrint(
              '🗑️ Deleted DB entry with id: ${order.id} for item ${uiItemToDelete.name}');
        }
      }

      // Remove the item from the UI list
      _orderList.removeAt(index);
      notifyListeners();
      debugPrint('✅ Successfully deleted item: ${uiItemToDelete.name}');
    } catch (e) {
      debugPrint('❌ Error deleting item: $e');
    }
  }

  Future<void> updateOrderComment(int index, String comment) async {
    if (index < 0 || index >= _orderList.length) {
      debugPrint('❌ Invalid index: $index');
      return;
    }

    final item = _orderList[index];

    try {
      final allOrders = await _dbHelper.getAllOrders();
      final matchingOrders = allOrders
          .where((order) =>
      order.code == item.code &&
          order.name == item.name &&
          order.size == item.size &&
          order.tableNo == item.tableNo &&
          order.hall == item.hall)
          .toList();

      for (var order in matchingOrders) {
        if (order.id != null) {
          await _dbHelper.updateOrderComment(order.id!, comment);
        }
      }

      _orderList[index] = item.copyWith(comment: comment);
      debugPrint('✅ Updated comment for ${matchingOrders.length} orders');

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error updating comment: $e');
    }
  }

  Future<void> clearAllOrders() async {
    try {
      await _dbHelper.deleteAllOrders();
      _orderList.clear();
      debugPrint('✅ All orders cleared from LOCAL DATABASE');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error clearing orders: $e');
    }
  }

  double get subtotal =>
      _orderList.fold(0, (sum, item) => sum + (item.price * item.qty));

  double get salesTax => subtotal * 0.08;

  double get discount => subtotal * 0.0;

  double get serviceCharges => subtotal * 0.05;

  double get grandTotal => subtotal + salesTax + serviceCharges - discount;

  OrderDetails getOrderDetails() {
    return OrderDetails(
      amount: subtotal,
      serviceChargePercent: 5.0,
      salesTaxPercent: 8.0,
      discountPercent: 0.0,
    );
  }

  void clearSelection() {
    _selectedFoodItem = null;
    _selectedServing = null;
    notifyListeners();
  }
}