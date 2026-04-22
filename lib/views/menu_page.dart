// views/menu_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/order_view_model.dart';
import '../models/order_model.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  String? selectedCategory;

  // Define categories with their associated food codes
  final Map<String, List<String>> categories = {
    "Steaks & BBQ": ["F01", "F03", "F04"],
    "Karahi": ["F06", "F07"],
    "Biryani & Rice": ["F02"],
    "Burgers": ["F05", "F08"],
    "Fast Food": ["F09", "F10"],
  };

  // Category icons
  final Map<String, IconData> categoryIcons = {
    "Steaks & BBQ": Icons.set_meal,
    "Karahi": Icons.soup_kitchen,
    "Biryani & Rice": Icons.rice_bowl,
    "Burgers": Icons.lunch_dining,
    "Fast Food": Icons.fastfood,
  };

  // Category colors
  final Map<String, Color> categoryColors = {
    "Steaks & BBQ": Colors.red.shade400,
    "Karahi": Colors.orange.shade400,
    "Biryani & Rice": Colors.amber.shade400,
    "Burgers": Colors.green.shade400,
    "Fast Food": Colors.blue.shade400,
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Show categories if no category is selected
        if (selectedCategory == null) {
          return _buildCategoriesView();
        }

        // Show menu items for selected category
        return _buildMenuItemsView(viewModel);
      },
    );
  }

  Widget _buildCategoriesView() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.teal.shade50,
          child: const Row(
            children: [
              Icon(Icons.restaurant_menu, color: Colors.teal, size: 28),
              SizedBox(width: 12),
              Text(
                "Select Category",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
        ),

        // Categories Grid
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.2,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories.keys.elementAt(index);
                final itemCount = categories[category]!.length;

                return InkWell(
                  onTap: () {
                    setState(() {
                      selectedCategory = category;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          categoryColors[category]!,
                          categoryColors[category]!.withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: categoryColors[category]!.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          categoryIcons[category],
                          size: 48,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          category,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "$itemCount Items",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItemsView(OrderViewModel viewModel) {
    // Get food items for selected category
    final categoryFoodCodes = categories[selectedCategory] ?? [];
    final categoryFoods = viewModel.foodItems
        .where((food) => categoryFoodCodes.contains(food.code))
        .toList();

    return Column(
      children: [
        // Header with back button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          color: Colors.teal.shade50,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.teal),
                onPressed: () {
                  setState(() {
                    selectedCategory = null;
                  });
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectedCategory ?? "",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ),
              Text(
                "${categoryFoods.length} Items",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.teal.shade700,
                ),
              ),
            ],
          ),
        ),

        // Menu Items Grid
        Expanded(
          child: categoryFoods.isEmpty
              ? const Center(
            child: Text(
              "No items available in this category",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          )
              : Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: categoryFoods.length,
              itemBuilder: (context, index) {
                final food = categoryFoods[index];
                return _buildFoodCard(food, viewModel);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFoodCard(FoodItem food, OrderViewModel viewModel) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showAddToOrderDialog(food, viewModel),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Food Image Placeholder
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: categoryColors[selectedCategory]?.withOpacity(0.2) ??
                      Colors.teal.shade100,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Icon(
                  Icons.restaurant,
                  size: 48,
                  color: categoryColors[selectedCategory] ?? Colors.teal,
                ),
              ),
            ),

            // Food Details
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Food Name
                    Text(
                      food.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Code and Price Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          food.code,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          "Rs ${food.price.toInt()}",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddToOrderDialog(FoodItem food, OrderViewModel viewModel) {
    int quantity = 1;

    // Set the food item in view model
    viewModel.updateFormWithFood(food.name, food.code);

    String? selectedServing = viewModel.dynamicServingOptions.isNotEmpty
        ? viewModel.dynamicServingOptions.first
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Calculate price based on serving
            double finalPrice = food.price;
            if (selectedServing != null &&
                viewModel.servingPrices.containsKey(food.name) &&
                viewModel.servingPrices[food.name]!.containsKey(selectedServing)) {
              finalPrice = viewModel.servingPrices[food.name]![selectedServing]!;
            }

            return AlertDialog(
              title: Text(
                food.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Food Code
                    Text(
                      "Code: ${food.code}",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Serving Size Dropdown
                    const Text(
                      "Select Serving Size:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedServing,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      isExpanded: true,
                      items: viewModel.dynamicServingOptions
                          .map((serving) => DropdownMenuItem(
                        value: serving,
                        child: Text(serving),
                      ))
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedServing = value;
                          viewModel.selectServing(value!);
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Quantity Selector
                    const Text(
                      "Quantity:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle, size: 32),
                          color: Colors.red,
                          onPressed: () {
                            if (quantity > 1) {
                              setDialogState(() => quantity--);
                            }
                          },
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "$quantity",
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle, size: 32),
                          color: Colors.green,
                          onPressed: () {
                            setDialogState(() => quantity++);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Price Display
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total:",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "Rs ${(finalPrice * quantity).toInt()}",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    // Add item to order
                    final success = await viewModel.addOrderItem(
                      code: food.code,
                      tableNo: "", // Will be filled in Order page
                      hall: "", // Will be filled in Order page
                      qty: quantity,
                    );

                    if (success && context.mounted) {
                      Navigator.of(dialogContext).pop();

                      // Show success message
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "${food.name} added to order!",
                          ),
                          backgroundColor: Colors.green,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  child: const Text("Add to Order"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}