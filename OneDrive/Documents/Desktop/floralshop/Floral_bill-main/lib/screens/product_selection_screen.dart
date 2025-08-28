import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/models.dart';
import '../../services/boxes.dart';

class ProductSelectionScreen extends StatefulWidget {
  ProductSelectionScreen({super.key});

  @override
  State<ProductSelectionScreen> createState() => _ProductSelectionScreenState();
}

class _ProductSelectionScreenState extends State<ProductSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  UnitType? _selectedUnitType;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsBox = Hive.box<Product>(Boxes.products);
    final categories = productsBox.values.map((p) => p.category).toSet().toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Products'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight * 2), // Adjusted height for two rows of filters
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey[200],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        value: _selectedCategory,
                        decoration: InputDecoration(
                          hintText: 'All Categories',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[200],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        ),
                        items: ['All', ...categories].map((category) {
                          return DropdownMenuItem<String?>(
                            value: category == 'All' ? null : category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<UnitType?>(
                        value: _selectedUnitType,
                        decoration: InputDecoration(
                          hintText: 'All Units',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[200],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        ),
                        items: [null, ...UnitType.values].map((unitType) {
                          return DropdownMenuItem<UnitType?>(
                            value: unitType,
                            child: Text(unitType == null ? 'All Units' : unitType.name),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedUnitType = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ), // Closing parenthesis for AppBar
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Product>(Boxes.products).listenable(),
        builder: (context, Box<Product> box, _) {
            final products = box.values.toList(); // Removed .where((p) => p.active)
            final filteredProducts = products.where((p) {
              final matchesSearchQuery = p.name.toLowerCase().contains(_searchQuery.toLowerCase());
              final matchesCategory = _selectedCategory == null || p.category == _selectedCategory;
              final matchesUnitType = _selectedUnitType == null || p.unit == _selectedUnitType;
              return matchesSearchQuery && matchesCategory && matchesUnitType;
            }).toList();

            if (filteredProducts.isEmpty) {
              return const Center(child: Text('No products found.'));
            }

            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          title: Text(product.name),
                          subtitle: Text('₹${product.sellingPrice.toStringAsFixed(2)} / ${product.unit.name}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.add_shopping_cart),
                            onPressed: () {
                              Navigator.of(context).pop(product); // Return selected product
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
    );
  }
}
