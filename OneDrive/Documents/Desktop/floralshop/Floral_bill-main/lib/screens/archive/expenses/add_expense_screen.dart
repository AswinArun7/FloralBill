import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../services/boxes.dart';
import '../../../models/expense.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({Key? key}) : super(key: key);

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String? _selectedCategory;
  late List<String> _allCategories;

  @override
  void initState() {
    super.initState();
    final defaults = <String>[
      'Salary-Monthly',
      'Salary-Daily',
      'Rent',
      'Utilities',
      'Transport',
      'Supplies',
      'Maintenance',
      'Miscellaneous',
    ];
    final existing = {
      for (final e in Hive.box<Expense>(Boxes.expenses).values) e.category
    };
    _allCategories = {...defaults, ...existing}.toList()..sort();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.simpleCurrency(locale: 'en_IN');
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _allCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedCategory = v),
                      validator: (v) => v == null || v.isEmpty ? 'Select category' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Add new category',
                    icon: const Icon(Icons.add),
                    onPressed: _addNewCategory,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Amount (${currency.currencySymbol})'),
                validator: (value) {
                  final v = double.tryParse((value ?? '').trim());
                  return (v == null || v <= 0) ? 'Enter valid amount' : null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description (optional)'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text('Save Expense'),
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      final id = const Uuid().v4();
                      final expense = Expense(
                        id: id,
                        date: DateTime.now(),
                        category: _selectedCategory!,
                        amount: double.tryParse(_amountController.text.trim()) ?? 0,
                        description: _descriptionController.text.trim(),
                      );
                      final box = Hive.box<Expense>(Boxes.expenses);
                      box.put(expense.id, expense);
                      Navigator.pop(context, true);
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: const [
                  Icon(Icons.history),
                  SizedBox(width: 8),
                  Text('Recent Expenses', style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: Hive.box<Expense>(Boxes.expenses).listenable(),
                  builder: (context, Box<Expense> box, _) {
                    final recentExpenses = box.values.toList()
                      ..sort((a, b) => b.date.compareTo(a.date));
                    final displayExpenses = recentExpenses.take(5).toList();
                    
                    if (displayExpenses.isEmpty) {
                      return const Center(
                        child: Text('No recent expenses', style: TextStyle(color: Colors.grey)),
                      );
                    }
                    
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: displayExpenses.length,
                      itemBuilder: (context, index) {
                        final expense = displayExpenses[index];
                        return ListTile(
                          leading: const Icon(Icons.receipt),
                          title: Text(expense.category),
                          subtitle: Text(
                            expense.description.isNotEmpty 
                                ? '${expense.description} • ${DateFormat('dd MMM yyyy').format(expense.date)}'
                                : DateFormat('dd MMM yyyy').format(expense.date),
                          ),
                          trailing: Text(
                            '₹${expense.amount.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addNewCategory() async {
    final controller = TextEditingController();
    final newCat = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('New category'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Enter category name'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(ctx).pop(controller.text.trim()), child: const Text('Add')),
          ],
        );
      },
    );
    if (newCat != null && newCat.isNotEmpty) {
      if (!_allCategories.contains(newCat)) {
        setState(() {
          _allCategories.add(newCat);
          _allCategories.sort();
        });
      }
      setState(() => _selectedCategory = newCat);
    }
  }
}
