// services/api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // 🔥 Change address only here
  static const String baseUrl = "http://192.168.1.7:8081";

  // ===================== GET FOODS =====================
  static Future<List<dynamic>> getFoods() async {
    try {
      final url = "$baseUrl/products.php";
      print("Fetching foods from: $url");

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data.containsKey('foods') && data['foods'] is List) {
          return data['foods'];
        } else {
          throw Exception("Invalid foods response");
        }
      } else {
        throw Exception("Failed to load foods");
      }
    } catch (e) {
      print("❌ getFoods error: $e");
      rethrow;
    }
  }

  // ===================== SERVING RULES =====================
  static Future<Map<String, Map<String, double>>> getServingRules() async {
    try {
      final url = "$baseUrl/serving.php";
      print("Fetching serving rules from: $url");

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final Map<String, Map<String, double>> result = {};
        final servingRules = data['servingRules'] as Map<String, dynamic>;

        servingRules.forEach((key, value) {
          result[key] = (value as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toDouble()));
        });

        return result;
      } else {
        throw Exception("Failed to load serving rules");
      }
    } catch (e) {
      print("❌ getServingRules error: $e");
      rethrow;
    }
  }

  // ===================== SAVE ORDER =====================
  static Future<bool> saveOrder(Map<String, dynamic> order) async {
    try {
      final url = "$baseUrl/save_order.php";
      print("Saving order to: $url");

      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: order.map((k, v) => MapEntry(k, v.toString())),
      );

      return response.statusCode == 200;
    } catch (e) {
      print("❌ saveOrder error: $e");
      return false;
    }
  }

  // ===================== UPDATE QTY =====================
  static Future<bool> updateQty(String foodCode, String qty) async {
    try {
      final url = "$baseUrl/update_qty.php";

      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: {"food_code": foodCode, "qty": qty},
      );

      return response.statusCode == 200;
    } catch (e) {
      print("❌ updateQty error: $e");
      return false;
    }
  }

  // ===================== SAVE COMMENT =====================
  static Future<bool> saveComment(String foodCode, String comment) async {
    try {
      final url = "$baseUrl/save_comment.php";

      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: {"food_code": foodCode, "comment": comment},
      );

      return response.statusCode == 200;
    } catch (e) {
      print("❌ saveComment error: $e");
      return false;
    }
  }

  // ===================== TEST CONNECTION =====================
  static Future<bool> testConnection() async {
    try {
      final url = "$baseUrl/products.php";
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print("❌ Connection failed: $e");
      return false;
    }
  }
}