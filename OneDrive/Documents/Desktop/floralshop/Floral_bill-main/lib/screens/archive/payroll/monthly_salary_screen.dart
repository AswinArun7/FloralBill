import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../models/employee.dart';
import '../../../models/expense.dart';
import '../../../services/boxes.dart';

class MonthlySalaryScreen extends StatelessWidget {
  const MonthlySalaryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.simpleCurrency(locale: 'en_IN');
    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Salary Payments')),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Employee>(Boxes.employees).listenable(),
        builder: (context, Box<Employee> empBox, _) {
          return ValueListenableBuilder(
            valueListenable: Hive.box<Expense>(Boxes.expenses).listenable(),
            builder: (context, Box<Expense> expBox, __) {
              final monthlyEmployees = empBox.values.where((e) => e.type == 'monthly').toList()
                ..sort((a, b) => a.name.compareTo(b.name));
              if (monthlyEmployees.isEmpty) {
                return const Center(child: Text('No monthly salary employees'));
              }
              final now = DateTime.now();
              final monthStart = DateTime(now.year, now.month, 1);
              final monthEnd = DateTime(now.year, now.month + 1, 1);
              final monthPayments = expBox.values.where((ex) =>
                ex.category == 'Salary-Monthly' && !ex.date.isBefore(monthStart) && ex.date.isBefore(monthEnd)
              ).toList();

              return ListView.builder(
                itemCount: monthlyEmployees.length,
                itemBuilder: (context, index) {
                  final e = monthlyEmployees[index];
                  final controller = TextEditingController(text: e.wage.toStringAsFixed(2));
                  final isPaid = monthPayments.any((ex) => ex.description.contains(e.name));
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person),
                              const SizedBox(width: 12),
                              Expanded(child: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                              Chip(
                                label: Text(isPaid ? 'Paid this month' : 'Not paid'),
                                backgroundColor: isPaid ? Colors.green[50] : Colors.orange[50],
                                labelStyle: TextStyle(color: isPaid ? Colors.green[800] : Colors.orange[800]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text('Monthly salary', style: TextStyle(color: Colors.black54, fontSize: 12)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: controller,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Amount',
                                    prefixIcon: Icon(Icons.currency_rupee),
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.payments),
                                label: const Text('Pay'),
                                onPressed: () async {
                                  final amount = double.tryParse(controller.text.trim());
                                  if (amount == null || amount <= 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Enter a valid amount')),
                                    );
                                    return;
                                  }
                                  final expense = Expense(
                                    id: const Uuid().v4(),
                                    date: DateTime.now(),
                                    category: 'Salary-Monthly',
                                    amount: amount,
                                    description: 'Monthly salary paid to ${e.name}',
                                  );
                                  await expBox.add(expense);
                                  e.salaryPaid = true;
                                  await e.save();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Paid ${currency.format(amount)} to ${e.name}')),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
