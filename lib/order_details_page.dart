import 'package:flutter/material.dart';

class OrderDetailsPage extends StatefulWidget {
  final double subtotal;
  final double salesTax;
  final double discount;
  final double serviceCharges;
  final double grandTotal;

  const OrderDetailsPage({
    super.key,
    required this.subtotal,
    required this.salesTax,
    required this.discount,
    required this.serviceCharges,
    required this.grandTotal,
  });

  @override
  State<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {
  late TextEditingController serviceChargesController;
  late TextEditingController salesTaxController;
  late TextEditingController discountController;

  double serviceChargesPercent = 5.0;
  double salesTaxPercent = 8.0;
  double discountPercent = 0.0;

  @override
  void initState() {
    super.initState();
    serviceChargesController = TextEditingController(text: '5');
    salesTaxController = TextEditingController(text: '8');
    discountController = TextEditingController(text: '0');
  }

  @override
  void dispose() {
    serviceChargesController.dispose();
    salesTaxController.dispose();
    discountController.dispose();
    super.dispose();
  }

  double get calculatedServiceCharges => widget.subtotal * (serviceChargesPercent / 100);
  double get calculatedSalesTax => widget.subtotal * (salesTaxPercent / 100);
  double get calculatedDiscount => widget.subtotal * (discountPercent / 100);
  double get calculatedGrandTotal => widget.subtotal + calculatedServiceCharges + calculatedSalesTax - calculatedDiscount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Details"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Amount Row
            _buildAmountRow(
              label: "Amount",
              value: widget.subtotal.toStringAsFixed(0),
            ),
            const SizedBox(height: 12),

            // Service Charges Row
            _buildCalculationRow(
              label: "Service Charges",
              percentController: serviceChargesController,
              calculatedValue: calculatedServiceCharges.toStringAsFixed(0),
              onPercentChanged: (value) {
                setState(() {
                  serviceChargesPercent = double.tryParse(value) ?? 0.0;
                });
              },
            ),
            const SizedBox(height: 12),

            // Sales Tax Row
            _buildCalculationRow(
              label: "Sales Tax",
              percentController: salesTaxController,
              calculatedValue: calculatedSalesTax.toStringAsFixed(0),
              onPercentChanged: (value) {
                setState(() {
                  salesTaxPercent = double.tryParse(value) ?? 0.0;
                });
              },
            ),
            const SizedBox(height: 12),

            // Discount Row
            _buildCalculationRow(
              label: "Discount",
              percentController: discountController,
              calculatedValue: calculatedDiscount.toStringAsFixed(0),
              onPercentChanged: (value) {
                setState(() {
                  discountPercent = double.tryParse(value) ?? 0.0;
                });
              },
            ),
            const SizedBox(height: 20),

            // Grand Total Row
            _buildAmountRow(
              label: "Grand Total",
              value: calculatedGrandTotal.toStringAsFixed(0),
              isGrandTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountRow({
    required String label,
    required String value,
    bool isGrandTotal = false,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              fontSize: isGrandTotal ? 16 : 15,
              fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Container(
            height: isGrandTotal ? 42 : 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: isGrandTotal ? 16 : 14,
                fontWeight: isGrandTotal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalculationRow({
    required String label,
    required TextEditingController percentController,
    required String calculatedValue,
    required Function(String) onPercentChanged,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // Percentage Input
        SizedBox(
          width: 60,
          height: 38,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: percentController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    onChanged: onPercentChanged,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Text(
                    '%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Calculated Value
        Expanded(
          flex: 2,
          child: Container(
            height: 38,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: Text(
              calculatedValue,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}