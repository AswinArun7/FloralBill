import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/boxes.dart';
import './product_selection_screen.dart'; // Corrected import path

class EditInvoiceScreen extends StatefulWidget {
  final Sale sale;
  final bool isViewOnly;

  const EditInvoiceScreen({super.key, required this.sale, this.isViewOnly = false});

  @override
  State<EditInvoiceScreen> createState() => _EditInvoiceScreenState();
}

class _EditInvoiceScreenState extends State<EditInvoiceScreen> {
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController = TextEditingController();
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cash;
  final List<SaleItem> _editedItems = [];
  final TextEditingController _discountController = TextEditingController();
  double _discount = 0.0;

  @override
  void initState() {
    super.initState();
    _customerNameController.text = widget.sale.customerName;
    _customerPhoneController.text = widget.sale.customerPhone;
    _selectedPaymentMethod = widget.sale.payment;
    _editedItems.addAll(widget.sale.items.map((e) => SaleItem.fromSaleItem(e))); // Deep copy
    _discountController.text = widget.sale.discount.toStringAsFixed(2);
    _discount = widget.sale.discount;

    _discountController.addListener(() {
      setState(() {
        _discount = double.tryParse(_discountController.text) ?? 0.0;
        if (_discount < 0) _discount = 0.0;
      });
    });
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  double get _currentSubtotal => _editedItems.fold(0.0, (a, it) => a + it.subtotal);
  double get _currentTotal => _currentSubtotal - _discount;
  double get _currentCost => _editedItems.fold(0.0, (a, it) => a + (it.costPrice * it.qty));
  double get _currentProfit => _currentTotal - _currentCost;

  // Helper to get available stock considering edited items
  double _getAvailableStock(Product product, SaleItem? currentItem) {
    final originalQty = currentItem?.qty ?? 0.0;
    final cartQty = _editedItems
        .where((item) => item.productId == product.id && item != currentItem)
        .fold(0.0, (a, b) => a + b.qty);
    return product.stock + originalQty - cartQty;
  }

  bool _canAddMoreToCart(Product product, SaleItem? currentItem, double quantityToAdd) {
    return _getAvailableStock(product, currentItem) >= quantityToAdd;
  }

  void _showStockLimitMessage(String productName, double availableStock) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cannot add $productName. Only ${availableStock.toStringAsFixed(1)} units available.'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Future<void> _saveChanges() async {
    // Validate and save logic here
    widget.sale
      ..customerName = _customerNameController.text.trim()
      ..customerPhone = _customerPhoneController.text.trim()
      ..payment = _selectedPaymentMethod
      ..items = _editedItems.toList()
      ..totalAmount = _currentTotal
      ..totalCost = _currentCost
      ..profit = _currentProfit
      ..discount = _discount;

    await widget.sale.save();
    if (mounted) {
      Navigator.of(context).pop(true); // Indicate success
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsBox = Hive.box<Product>(Boxes.products);
    final cur = NumberFormat.simpleCurrency(locale: 'en_IN');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isViewOnly ? 'Invoice Details' : 'Edit Invoice'),
        actions: [
          if (!widget.isViewOnly)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveChanges,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer Details Section (similar to BillingTab)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Information', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customerNameController,
                      decoration: const InputDecoration(labelText: 'Customer Name'),
                      readOnly: widget.isViewOnly,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customerPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone Number'),
                      readOnly: widget.isViewOnly,
                    ),
                    const SizedBox(height: 16),
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold)),
                    Row(
                      children: PaymentMethod.values.map((method) => Expanded(
                        child: RadioListTile<PaymentMethod>(
                          title: Text(method.name.toUpperCase()),
                          value: method,
                          groupValue: _selectedPaymentMethod,
                          onChanged: widget.isViewOnly ? null : (value) {
                            setState(() {
                              _selectedPaymentMethod = value!;
                            });
                          },
                        ),
                      )).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Discount Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Discount', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _discountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Discount Amount',
                        prefixText: '₹',
                        border: OutlineInputBorder(),
                      ),
                      readOnly: widget.isViewOnly,
                      onChanged: (value) {
                        setState(() {
                          _discount = double.tryParse(value) ?? 0.0;
                          if (_discount < 0) _discount = 0.0;
                          if (_discount > _currentSubtotal) _discount = _currentSubtotal;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Items Section
            const Text('Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_editedItems.isEmpty)
              const Center(child: Text('No items in this invoice.'))
            else
              ..._editedItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final product = productsBox.get(item.productId);
                if (product == null) return const SizedBox.shrink();

                final increment = product.unit == UnitType.kg ? 0.5 : 1.0;
                final decrement = product.unit == UnitType.kg ? 0.5 : 1.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                            if (!widget.isViewOnly)
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                onPressed: () {
                                  setState(() {
                                    _editedItems.removeAt(index);
                                  });
                                },
                              ),
                          ],
                        ),
                        Text('Category: ${product.category}'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: item.sellingPrice.toStringAsFixed(2),
                                keyboardType: TextInputType.number, // Changed to number for consistency
                                decoration: const InputDecoration(
                                  labelText: 'Unit Price',
                                  prefixText: '₹',
                                  border: OutlineInputBorder(),
                                ),
                                readOnly: widget.isViewOnly,
                                onChanged: (value) {
                                  setState(() {
                                    final newPrice = double.tryParse(value) ?? 0.0;
                                    item.sellingPrice = newPrice;
                                    item.subtotal = item.qty * newPrice;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: widget.isViewOnly ? null : () {
                                      setState(() {
                                        if (item.qty > decrement) {
                                          item.qty -= decrement;
                                          item.subtotal = item.qty * item.sellingPrice;
                                        }
                                      });
                                    },
                                  ),
                                  Text(item.qty.toStringAsFixed(product.unit == UnitType.kg ? 1 : 0)),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: widget.isViewOnly ? null : (_canAddMoreToCart(product, item, increment) ? () {
                                      setState(() {
                                        item.qty += increment;
                                        item.subtotal = item.qty * item.sellingPrice;
                                      });
                                    } : null),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Subtotal: ${cur.format(item.subtotal)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            const SizedBox(height: 16),
            if (!widget.isViewOnly)
              ElevatedButton.icon(
                onPressed: () async {
                  final selectedProduct = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProductSelectionScreen(),
                    ),
                  );
                  if (selectedProduct != null && selectedProduct is Product) {
                    final p = selectedProduct;
                    final increment = p.unit == UnitType.kg ? 0.5 : 1.0;

                    if (_canAddMoreToCart(p, null, increment)) {
                      final it = SaleItem()
                        ..productId = p.id
                        ..qty = increment
                        ..sellingPrice = p.sellingPrice
                        ..costPrice = p.costPrice
                        ..subtotal = p.sellingPrice * increment
                        ..unitLabel = p.unit.name;
                      setState(() => _editedItems.add(it));
                    } else {
                      _showStockLimitMessage(p.name, _getAvailableStock(p, null));
                    }
                  }
                },
                icon: const Icon(Icons.add), label: const Text('Add Product')),
            const SizedBox(height: 16),
            // Totals Summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal'),
                        Text(cur.format(_currentSubtotal)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Discount'),
                        Text(cur.format(_discount)),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(cur.format(_currentTotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!widget.isViewOnly)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  child: const Text('Save Changes'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
