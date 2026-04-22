// models/order_model.dart

class OrderItem {
  final int? id;
  final String code;
  final String name;
  final int qty;
  final double price;
  final String size;
  final String tableNo;
  final String hall;
  final String createdAt;
  final String comment;

  OrderItem({
    this.id,
    required this.code,
    required this.name,
    required this.qty,
    required this.price,
    required this.size,
    required this.tableNo,
    required this.hall,
    required this.createdAt,
    this.comment = '',
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'],
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      qty: map['qty'] ?? 1,
      price: (map['price'] is num)
          ? (map['price'] as num).toDouble()
          : (double.tryParse(map['price'].toString()) ?? 0.0),
      size: map['size'] ?? '',
      tableNo: map['table_no'] ?? '',
      hall: map['hall'] ?? '',
      createdAt: map['created_at'] ?? DateTime.now().toIso8601String(),
      comment: map['comment'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'name': name,
      'qty': qty,
      'price': price,
      'size': size,
      'table_no': tableNo,
      'hall': hall,
      'created_at': createdAt,
      'comment': comment,
    };
  }

  OrderItem copyWith({
    int? id,
    String? code,
    String? name,
    int? qty,
    double? price,
    String? size,
    String? tableNo,
    String? hall,
    String? createdAt,
    String? comment,
  }) {
    return OrderItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      qty: qty ?? this.qty,
      price: price ?? this.price,
      size: size ?? this.size,
      tableNo: tableNo ?? this.tableNo,
      hall: hall ?? this.hall,
      createdAt: createdAt ?? this.createdAt,
      comment: comment ?? this.comment,
    );
  }

  double get total => qty * price;
}

class FoodItem {
  final String code;
  final String name;
  final double price;

  FoodItem({
    required this.code,
    required this.name,
    required this.price,
  });

  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] is num)
          ? (map['price'] as num).toDouble()
          : (double.tryParse(map['price'].toString()) ?? 0.0),
    );
  }

  String get displayName => "$code - $name";
}

class OrderDetails {
  final double amount;
  final double serviceChargePercent;
  final double salesTaxPercent;
  final double discountPercent;

  OrderDetails({
    required this.amount,
    this.serviceChargePercent = 5.0,
    this.salesTaxPercent = 8.0,
    this.discountPercent = 0.0,
  });

  double get serviceCharge => amount * (serviceChargePercent / 100);
  double get salesTax => amount * (salesTaxPercent / 100);
  double get discount => amount * (discountPercent / 100);
  double get grandTotal => amount + serviceCharge + salesTax - discount;
}