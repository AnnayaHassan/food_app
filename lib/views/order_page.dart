// views/order_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/order_view_model.dart';
import '../order_details_page.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController qtyController = TextEditingController(text: "1");
  final TextEditingController foodController = TextEditingController();
  final TextEditingController tableController = TextEditingController();
  final TextEditingController hallController = TextEditingController();
  final TextEditingController foodAutocompleteController = TextEditingController();

  final GlobalKey addButtonKey = GlobalKey();
  final FocusNode addButtonFocusNode = FocusNode();
  final FocusNode qtyFocusNode = FocusNode(); // 🔥 NEW: FocusNode for quantity field

  // 🔥 KEY TO FORCE AUTOCOMPLETE REBUILD
  int _autocompleteKey = 0;

  @override
  void initState() {
    super.initState();

    // 🔥 NEW: Add listener to select all text when quantity field is focused
    qtyFocusNode.addListener(() {
      if (qtyFocusNode.hasFocus) {
        qtyController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: qtyController.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    codeController.dispose();
    qtyController.dispose();
    foodController.dispose();
    foodAutocompleteController.dispose();
    tableController.dispose();
    hallController.dispose();
    addButtonFocusNode.dispose();
    qtyFocusNode.dispose(); // 🔥 NEW: Dispose focus node
    super.dispose();
  }

  Future<void> _focusAddButton() async {
    FocusScope.of(context).unfocus();
    await Future.delayed(const Duration(milliseconds: 100));
    addButtonFocusNode.requestFocus();
    final btnContext = addButtonKey.currentContext;
    if (btnContext != null) {
      Scrollable.ensureVisible(btnContext);
    }
  }

  /// 🔥 NEW FUNCTION: Clear all orders and reset form
  Future<void> _clearAllOrdersAndResetForm(OrderViewModel viewModel) async {
    // Clear all saved orders from local database
    await viewModel.clearAllOrders();

    // Clear all form fields
    codeController.clear();
    foodController.clear();
    foodAutocompleteController.clear();
    qtyController.text = "1";
    tableController.clear();
    hallController.clear();

    // Reset view model selections
    viewModel.clearSelection();

    // Increment key to force autocomplete rebuild
    _autocompleteKey++;

    // Force rebuild
    setState(() {});

    // Focus add button after clearing
    await _focusAddButton();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.isLoading) {
          return const Scaffold(
            resizeToAvoidBottomInset: false,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("Loading food items..."),
                ],
              ),
            ),
          );
        }

        if (viewModel.foodItems.isEmpty) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    "No food items found!",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text("Please check your server connection."),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => viewModel.initialize(),
                    icon: const Icon(Icons.refresh),
                    label: const Text("Retry"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final screenWidth = MediaQuery.of(context).size.width;
        final raw = screenWidth * 0.13;
        final numericColWidth = (raw.clamp(50.0, 90.0)) as double;
        const double bottomButtonsHeight = 66.0;

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            viewInsets: EdgeInsets.zero,
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top,
                      bottom: bottomButtonsHeight + 8,
                    ),
                    itemCount: viewModel.orderList.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _formSection(viewModel, numericColWidth);
                      }

                      final item = viewModel.orderList[index - 1];

                      if (index == 1) {
                        return Column(
                          children: [
                            _listHeader(numericColWidth),
                            _orderRow(index - 1, item, numericColWidth, viewModel),
                          ],
                        );
                      }
                      return _orderRow(index - 1, item, numericColWidth, viewModel);
                    },
                  ),
                ),
                Container(
                  height: bottomButtonsHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: _bottomButtons(viewModel),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _formSection(OrderViewModel viewModel, double numericColWidth) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: tableController,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration("Table No"),
                  onEditingComplete: _focusAddButton,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildHallAutoComplete(viewModel),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildFoodAutoComplete(viewModel),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: codeController,
                  decoration: _inputDecoration("Code"),
                  onChanged: (code) {
                    final food = viewModel.searchByCode(code);
                    if (food != null) {
                      viewModel.updateFormWithFood(food.name, food.code);
                      foodController.text = food.displayName;
                      foodAutocompleteController.text = food.displayName;
                      codeController.text = food.code;
                      _focusAddButton();
                    }
                  },
                  onEditingComplete: _focusAddButton,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: qtyController,
                  focusNode: qtyFocusNode, // 🔥 NEW: Attach focus node
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration("Qty"),
                  onEditingComplete: _focusAddButton,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  value: viewModel.selectedServing,
                  decoration: _inputDecoration("Serving"),
                  isExpanded: true,
                  items: viewModel.dynamicServingOptions
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) viewModel.selectServing(v);
                    _focusAddButton();
                  },
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    key: addButtonKey,
                    focusNode: addButtonFocusNode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _addItemToList(viewModel),
                    child: const Text(
                      "Add",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHallAutoComplete(OrderViewModel viewModel) {
    return DropdownButtonFormField<String?>(
      value: viewModel.selectedHall,
      decoration: _inputDecoration("Hall "),
      isExpanded: true,
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text("-- Select Hall --"),
        ),
        ...viewModel.halls.map((hall) => DropdownMenuItem<String?>(
          value: hall,
          child: Text(hall),
        )),
      ],
      onChanged: (value) {
        viewModel.selectHall(value);
        if (value != null) {
          hallController.text = value;
        } else {
          hallController.clear();
        }
        _focusAddButton();
      },
    );
  }

  Widget _buildFoodAutoComplete(OrderViewModel viewModel) {
    return Autocomplete<String>(
      key: ValueKey('food_$_autocompleteKey'),
      optionsBuilder: (TextEditingValue value) {
        if (value.text.isEmpty) {
          return viewModel.foodDisplayList;
        }
        return viewModel.foodDisplayList.where((item) {
          return item.toLowerCase().contains(value.text.toLowerCase());
        });
      },
      onSelected: (String value) {
        final parts = value.split(" - ");
        if (parts.length >= 2) {
          final code = parts.first;
          final name = parts.last;
          viewModel.updateFormWithFood(name, code);
          codeController.text = code;
          foodController.text = value;
        }
        _focusAddButton();
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) {
        if (foodAutocompleteController.text.isNotEmpty && controller.text != foodAutocompleteController.text) {
          controller.text = foodAutocompleteController.text;
          controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length),
          );
        }

        controller.addListener(() {
          if (controller.text != foodAutocompleteController.text) {
            foodAutocompleteController.text = controller.text;
            foodController.text = controller.text;
          }
        });

        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: "Select Food Item",
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            hintText: viewModel.foodItems.isEmpty
                ? "No items available"
                : "Search or select food item",
          ),
          onSubmitted: (_) => _focusAddButton(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return ListTile(
                    title: Text(option),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  void _addItemToList(OrderViewModel viewModel) async {
    // Basic validation
    if (codeController.text.isEmpty) {
      return;
    }

    // Check if food exists
    final food = viewModel.searchByCode(codeController.text);
    if (food == null) {
      return;
    }

    final qty = int.tryParse(qtyController.text) ?? 1;

    // Use empty string for table and hall if not provided
    final tableNo = tableController.text.isEmpty ? "" : tableController.text;
    final hall = viewModel.selectedHall ?? "";

    // 🔥 Item is saved to LOCAL DATABASE here
    final success = await viewModel.addOrderItem(
      code: codeController.text,
      tableNo: tableNo,
      hall: hall,
      qty: qty,
    );

    if (success) {
      // ✅ CLEAR ONLY FOOD-RELATED FIELDS (Keep Table & Hall)
      codeController.clear();
      foodController.clear();
      foodAutocompleteController.clear();
      qtyController.text = "1";

      // Reset view model food selection only
      viewModel.clearSelection();

      // 🔥 INCREMENT KEY TO FORCE AUTOCOMPLETE REBUILD
      _autocompleteKey++;

      // Force rebuild
      setState(() {});

      _focusAddButton();
    }
  }

  Widget _listHeader(double numericColWidth) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      color: Colors.grey.shade200,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              "Item Description",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(
            width: numericColWidth,
            child: const Center(
              child: Text("Qty", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          SizedBox(
            width: numericColWidth,
            child: const Center(
              child: Text("Price", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          SizedBox(
            width: numericColWidth,
            child: const Center(
              child: Text("Total", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _orderRow(int index, item, double numericColWidth, OrderViewModel viewModel) {
    final title = "${item.code}-${item.name} (${item.size})";

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _commentPopup(index, item, viewModel),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: item.comment.isNotEmpty
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _changeQuantityPopup(index, item, viewModel),
            child: _qtyCellCenter("${item.qty}", numericColWidth),
          ),
          GestureDetector(
            onTap: () => _changeQuantityPopup(index, item, viewModel),
            child: _qtyCellCenter("${item.price.toInt()}", numericColWidth),
          ),
          GestureDetector(
            onTap: () => _changeQuantityPopup(index, item, viewModel),
            child: _qtyCellCenter("${item.total.toInt()}", numericColWidth),
          ),
          SizedBox(
            width: 40,
            child: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: () {
                viewModel.deleteOrderItem(index);
                _focusAddButton();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtyCellCenter(String v, double width) {
    return SizedBox(
      width: width,
      child: Center(
        child: Text(v, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
      ),
    );
  }

  void _changeQuantityPopup(int index, item, OrderViewModel viewModel) {
    int currentQty = item.qty;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setPopup) {
            return GestureDetector(
              onTap: () => FocusScope.of(dialogContext).unfocus(),
              child: Dialog(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Change Quantity",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle, size: 32),
                            onPressed: () {
                              if (currentQty > 1) setPopup(() => currentQty--);
                            },
                          ),
                          Text(
                            "$currentQty",
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle, size: 32),
                            onPressed: () => setPopup(() => currentQty++),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                                _focusAddButton();
                              },
                              child: const Text("Cancel"),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal,
                              ),
                              onPressed: () async {
                                Navigator.of(dialogContext).pop();
                                await viewModel.updateOrderQuantity(index, currentQty);
                                _focusAddButton();
                              },
                              child: const Text("OK", style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _commentPopup(int index, item, OrderViewModel viewModel) {
    final controller = TextEditingController(text: item.comment);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Add Comment",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: "Enter your comment here",
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _focusAddButton();
                        },
                        child: const Text("Cancel"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                        ),
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          await viewModel.updateOrderComment(index, controller.text);
                          _focusAddButton();
                        },
                        child: const Text("Save", style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomButtons(OrderViewModel viewModel) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14),
                // 🔥 CHANGED: Square shape like Add button
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderDetailsPage(
                      subtotal: viewModel.subtotal,
                      discount: viewModel.discount,
                      salesTax: viewModel.salesTax,
                      serviceCharges: viewModel.serviceCharges,
                      grandTotal: viewModel.grandTotal,
                    ),
                  ),
                ).then((_) => _focusAddButton());
              },
              child: const Text(
                "Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 14),
                // 🔥 CHANGED: Square shape like Add button
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: viewModel.isSaving
                  ? null
                  : () async {
                // Save all orders to server
                await viewModel.saveAllOrdersToServer();

                // 🔥 Call the extracted function
                if (mounted) {
                  await _clearAllOrdersAndResetForm(viewModel);
                }
              },
              child: viewModel.isSaving
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                "Save",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }
}