// dine_pro.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'view_models/order_view_model.dart';
import 'views/menu_page.dart';
import 'views/order_page.dart';
import 'views/running_page.dart';
class DinePro extends StatefulWidget {
  const DinePro({super.key});

  @override
  State<DinePro> createState() => _DineProState();
}

class _DineProState extends State<DinePro> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.teal,
        title: const Text(
          "Dine Pro",
          style: TextStyle(fontSize: 20, color: Colors.white),
        ),
        actions: [
          // 🔥 REFRESH BUTTON - Clears all orders instantly (no popup)
          IconButton(
            onPressed: () async {
              await context.read<OrderViewModel>().clearAllOrders();

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Page refreshed successfully!"),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: "Refresh and clear all orders",
          ),

        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.dining_outlined), text: "Menu"),
            Tab(icon: Icon(Icons.add_shopping_cart_outlined), text: "Order"),
            Tab(icon: Icon(Icons.flash_on_outlined), text: "Running"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          MenuPage(),
          OrderPage(),
          RunningPage(),
        ],
      ),
    );
  }
}