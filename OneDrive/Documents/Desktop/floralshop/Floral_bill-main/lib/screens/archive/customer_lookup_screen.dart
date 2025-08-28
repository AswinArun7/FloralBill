import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/boxes.dart';
import '../edit_invoice_screen.dart';

class CustomerLookupScreen extends StatefulWidget {
  const CustomerLookupScreen({Key? key}) : super(key: key);

  @override
  State<CustomerLookupScreen> createState() => _CustomerLookupScreenState();
}

class _CustomerLookupScreenState extends State<CustomerLookupScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Sale> _customerInvoices = [];
  List<Customer> _foundCustomers = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _searchCustomers(''); // Populate with all customers initially
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchCustomers(_searchController.text);
  }

  void _searchCustomers(String query) {
    final salesBox = Hive.box<Sale>(Boxes.sales);
    final allSales = salesBox.values.toList();

    final Set<String> uniqueCustomers = {};
    final List<Customer> customers = [];

    // If query is empty, list all unique customers
    if (query.isEmpty) {
      for (final sale in allSales) {
        final customerIdentifier = '${sale.customerName}_${sale.customerPhone}';
        if (!uniqueCustomers.contains(customerIdentifier) && sale.customerName.isNotEmpty) {
          uniqueCustomers.add(customerIdentifier);
          customers.add(Customer(
            name: sale.customerName,
            phone: sale.customerPhone,
          ));
        }
      }
    } else {
      // Otherwise, filter by query
      for (final sale in allSales) {
        if (sale.customerName.toLowerCase().contains(query.toLowerCase()) ||
            sale.customerPhone.contains(query)) {
          final customerIdentifier = '${sale.customerName}_${sale.customerPhone}';
          if (!uniqueCustomers.contains(customerIdentifier)) {
            uniqueCustomers.add(customerIdentifier);
            customers.add(Customer(
              name: sale.customerName,
              phone: sale.customerPhone,
            ));
          }
        }
      }
    }

    setState(() {
      _foundCustomers = customers;
      _customerInvoices = []; // Clear invoices when searching for customers
    });
  }

  void _viewCustomerInvoices(String customerName, String customerPhone) {
    final salesBox = Hive.box<Sale>(Boxes.sales);
    final invoices = salesBox.values
        .where((sale) =>
            sale.customerName == customerName &&
            sale.customerPhone == customerPhone)
        .toList();

    setState(() {
      _customerInvoices = invoices;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cur = NumberFormat.simpleCurrency(locale: 'en_IN');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Lookup'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search by Customer Name or Phone',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            if (_foundCustomers.isEmpty && _customerInvoices.isEmpty && _searchController.text.isNotEmpty)
              const Expanded(
                child: Center(
                  child: Text('No customers found.'),
                ),
              )
            else if (_foundCustomers.isNotEmpty && _customerInvoices.isEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: _foundCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = _foundCustomers[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(customer.name),
                        subtitle: Text(customer.phone.isNotEmpty ? customer.phone : 'No phone number'),
                        onTap: () => _viewCustomerInvoices(customer.name, customer.phone),
                      ),
                    );
                  },
                ),
              )
            else if (_customerInvoices.isNotEmpty)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invoices for ${_customerInvoices.first.customerName}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _customerInvoices.length,
                        itemBuilder: (context, index) {
                          final invoice = _customerInvoices[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text('Invoice ID: ${invoice.id}'),
                              subtitle: Text(DateFormat('MMM dd, yyyy - hh:mm a').format(invoice.date)),
                              trailing: Text(
                                cur.format(invoice.totalAmount),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => EditInvoiceScreen(sale: invoice, isViewOnly: true),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox.shrink(), // Should not happen, but for safety
          ],
        ),
      ),
    );
  }
}

// Helper class to represent a customer for display purposes
class Customer {
  final String name;
  final String phone;

  Customer({required this.name, required this.phone});
}
