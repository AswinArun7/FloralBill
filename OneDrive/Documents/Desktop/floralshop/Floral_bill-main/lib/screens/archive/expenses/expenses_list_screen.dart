import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../../services/boxes.dart';
import '../../../models/expense.dart';

class ExpensesListScreen extends StatefulWidget {
  const ExpensesListScreen({Key? key}) : super(key: key);

  @override
  State<ExpensesListScreen> createState() => _ExpensesListScreenState();
}

class _ExpensesListScreenState extends State<ExpensesListScreen> with SingleTickerProviderStateMixin {
  String _filter = 'all'; // all | salary | other
  late TabController _tab;
  DateTime _anchor = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.simpleCurrency(locale: 'en_IN');
    final dateFmt = DateFormat('dd MMM yyyy');
    final monthFmt = DateFormat('MMMM yyyy');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Daily'),
            Tab(text: 'Monthly'),
            Tab(text: 'Yearly'),
          ],
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Expense>(Boxes.expenses).listenable(),
        builder: (context, Box<Expense> box, _) {
          DateTime rangeStart;
          DateTime rangeEnd;
          if (_tab.index == 0) {
            rangeStart = DateTime(_anchor.year, _anchor.month, _anchor.day);
            rangeEnd = rangeStart.add(const Duration(days: 1));
          } else if (_tab.index == 1) {
            rangeStart = DateTime(_anchor.year, _anchor.month, 1);
            rangeEnd = DateTime(_anchor.year, _anchor.month + 1, 1);
          } else {
            rangeStart = DateTime(_anchor.year, 1, 1);
            rangeEnd = DateTime(_anchor.year + 1, 1, 1);
          }

          final all = box.values
              .where((e) => !e.date.isBefore(rangeStart) && e.date.isBefore(rangeEnd))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));

          final salaryMonthly = all.where((e) => e.category == 'Salary-Monthly').fold<double>(0, (s, e) => s + e.amount);
          final salaryDaily = all.where((e) => e.category == 'Salary-Daily').fold<double>(0, (s, e) => s + e.amount);
          final otherExpenses = all.where((e) => !(e.category == 'Salary-Monthly' || e.category == 'Salary-Daily'))
              .fold<double>(0, (s, e) => s + e.amount);
          final totalSalary = salaryMonthly + salaryDaily;
          final netExpenses = totalSalary + otherExpenses;

          List<Expense> filtered = all;
          if (_filter == 'salary') {
            filtered = all.where((e) => e.category == 'Salary-Monthly' || e.category == 'Salary-Daily').toList();
          } else if (_filter == 'other') {
            filtered = all.where((e) => !(e.category == 'Salary-Monthly' || e.category == 'Salary-Daily')).toList();
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() => _anchor = _previous(_anchor)),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _pickPeriod,
                        icon: const Icon(Icons.date_range),
                        label: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _tab.index == 0
                                ? dateFmt.format(_anchor)
                                : _tab.index == 1
                                    ? monthFmt.format(_anchor)
                                    : _anchor.year.toString(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() => _anchor = _next(_anchor)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.summarize),
                              const SizedBox(width: 8),
                              const Text('Totals', style: TextStyle(fontWeight: FontWeight.w600)),
                            ]),
                            const SizedBox(height: 8),
                            _row('Monthly Salaries', currency.format(salaryMonthly)),
                            _row('Daily Wages', currency.format(salaryDaily)),
                            _row('Other Expenses', currency.format(otherExpenses)),
                            const Divider(height: 20),
                            _row('Net Expense', currency.format(netExpenses), isBold: true),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _filter == 'all',
                          onSelected: (_) => setState(() => _filter = 'all'),
                        ),
                        ChoiceChip(
                          label: const Text('Salary Only'),
                          selected: _filter == 'salary',
                          onSelected: (_) => setState(() => _filter = 'salary'),
                        ),
                        ChoiceChip(
                          label: const Text('Other Only'),
                          selected: _filter == 'other',
                          onSelected: (_) => setState(() => _filter = 'other'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(child: Text('No expense records')),
                      )
                    else
                      ...filtered.map((e) => ListTile(
                        leading: Icon(
                          e.category == 'Salary-Monthly' || e.category == 'Salary-Daily' ? Icons.wallet : Icons.receipt,
                        ),
                        title: Text(e.description.isNotEmpty ? e.description : e.category),
                        subtitle: Text(dateFmt.format(e.date)),
                        trailing: Text(
                          currency.format(e.amount),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String title, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(title, style: TextStyle(fontWeight: isBold ? FontWeight.w600 : FontWeight.normal))),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }

  DateTime _previous(DateTime d) {
    if (_tab.index == 0) {
      return d.subtract(const Duration(days: 1));
    } else if (_tab.index == 1) {
      final y = d.year;
      final m = d.month == 1 ? 12 : d.month - 1;
      final ny = d.month == 1 ? y - 1 : y;
      return DateTime(ny, m, 1);
    } else {
      return DateTime(d.year - 1, 1, 1);
    }
  }

  DateTime _next(DateTime d) {
    if (_tab.index == 0) {
      return d.add(const Duration(days: 1));
    } else if (_tab.index == 1) {
      final y = d.year;
      final m = d.month == 12 ? 1 : d.month + 1;
      final ny = d.month == 12 ? y + 1 : y;
      return DateTime(ny, m, 1);
    } else {
      return DateTime(d.year + 1, 1, 1);
    }
  }

  Future<void> _pickPeriod() async {
    if (_tab.index == 0) {
      final picked = await showDatePicker(
        context: context,
        initialDate: _anchor,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked != null) setState(() => _anchor = picked);
    } else if (_tab.index == 1) {
      final picked = await _showMonthYearPicker(
        context: context,
        initialYear: _anchor.year,
        initialMonth: _anchor.month,
      );
      if (picked != null) setState(() => _anchor = picked);
    } else {
      // Year picker dialog
      final selected = await showDialog<int>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: const Text('Select year'),
            content: SizedBox(
              width: 300,
              height: 300,
              child: YearPicker(
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                initialDate: DateTime(_anchor.year),
                selectedDate: DateTime(_anchor.year),
                onChanged: (date) => Navigator.of(ctx).pop(date.year),
              ),
            ),
          );
        },
      );
      if (selected != null) setState(() => _anchor = DateTime(selected, 1, 1));
    }
  }

  Future<DateTime?> _showMonthYearPicker({
    required BuildContext context,
    required int initialYear,
    required int initialMonth,
  }) async {
    return showDialog<DateTime>(
      context: context,
      builder: (ctx) {
        int selectedYear = initialYear;
        int selectedMonth = initialMonth;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Select month and year'),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 200,
                      child: YearPicker(
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDate: DateTime(selectedYear),
                        selectedDate: DateTime(selectedYear),
                        onChanged: (date) {
                          setStateDialog(() {
                            selectedYear = date.year;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(12, (i) {
                        final m = i + 1;
                        final isSelected = m == selectedMonth;
                        return ChoiceChip(
                          label: Text(DateFormat('MMM').format(DateTime(2000, m, 1))),
                          selected: isSelected,
                          onSelected: (_) {
                            setStateDialog(() {
                              selectedMonth = m;
                            });
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop(DateTime(selectedYear, selectedMonth, 1));
                  },
                  child: const Text('Select'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
