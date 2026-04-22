import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'view_models/order_view_model.dart';
import 'dine_pro.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OrderViewModel()..initialize(),
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: DinePro(),
      ),
    );
  }
}