import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart'; // Import Provider
import '../../models/models.dart';
import '../../services/auth_service.dart'; // Import AuthService
import '../../services/boxes.dart';
import '../edit_invoice_screen.dart'; // Corrected import for EditInvoiceScreen

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});
  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> with SingleTickerProviderStateMixin {
  late TabController _tab;
  DateTime _dailyAnchor = DateTime.now();
  DateTime _monthlyAnchor = DateTime.now();
  DateTime _yearlyAnchor = DateTime.now();
  late bool _isAdmin; // Added to store admin status

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
    // Initialize _isAdmin in initState
    _isAdmin = context.read<AuthService>().isAdmin;
    if (!_isAdmin) {
      _tab.index = 0; // Force worker to daily tab
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  DateTime get _currentAnchor {
    switch (_tab.index) {
      case 0: return _dailyAnchor;
      case 1: return _monthlyAnchor;
      case 2: return _yearlyAnchor;
      default: return _dailyAnchor;
    }
  }

  void _updateCurrentAnchor(DateTime newValue) {
    switch (_tab.index) {
      case 0: 
        setState(() => _dailyAnchor = newValue);
        break;
      case 1: 
        setState(() => _monthlyAnchor = newValue);
        break;
      case 2: 
        setState(() => _yearlyAnchor = newValue);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sales = Hive.box<Sale>(Boxes.sales).values.toList();
    final expenses = Hive.box<Expense>(Boxes.expenses).values.toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _updateCurrentAnchor(_previous(_currentAnchor)),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: _pickPeriod,
                  icon: const Icon(Icons.date_range),
                  label: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _tab.index == 0
                          ? DateFormat('dd MMM yyyy').format(_dailyAnchor)
                          : _tab.index == 1
                              ? DateFormat('MMMM yyyy').format(_monthlyAnchor)
                              : DateFormat('yyyy').format(_yearlyAnchor),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _updateCurrentAnchor(_next(_currentAnchor)),
              ),
            ],
          ),
        ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(controller: _tab, tabs: _isAdmin ? const [Tab(text:'Daily'), Tab(text:'Monthly'), Tab(text:'Yearly')] : const [Tab(text:'Daily')])),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: _isAdmin ? [
              _buildDaily(sales, expenses),
              _buildMonthly(sales, expenses),
              _buildYearly(sales, expenses),
            ] : [
              _buildDaily(sales, expenses),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(String title, String value, IconData icon, {bool isNet = false}){
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ])),
          ],
        ),
      ),
    );
  }

  Widget _empty(){
    return Card(
      margin: const EdgeInsets.all(12),
      child: SizedBox(height: 160, child: Center(child: Text('No data for this period', style: TextStyle(color: Colors.grey.shade700)))),
    );
  }

  Widget _buildDaily(List<Sale> sales, List<Expense> expenses){
    final cur = NumberFormat.simpleCurrency(locale: 'en_IN');
    final daySales = sales.where((s)=>_isSameDay(s.date, _dailyAnchor)).toList();
    final dayExpenses = expenses.where((e)=>_isSameDay(e.date, _dailyAnchor)).toList();
    
    final revenue = daySales.fold(0.0, (a,s)=>a+s.totalAmount);
    final grossProfit = daySales.fold(0.0, (a,s)=>a+s.profit);
    final totalExpenses = dayExpenses.fold(0.0, (a,e)=>a+e.amount);
    final netProfit = grossProfit - totalExpenses;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Daily Report for ${DateFormat.yMMMd().format(_dailyAnchor)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _card('Total Revenue', cur.format(revenue), Icons.attach_money),
        _card('Gross Profit', cur.format(grossProfit), Icons.trending_up),
        _card('Total Expenses', cur.format(totalExpenses), Icons.money_off),
        _card('Net Profit', cur.format(netProfit), Icons.account_balance_wallet, isNet: true),
        _card('Total Invoices', '${daySales.length}', Icons.receipt_long),
        
        const SizedBox(height: 24),
        Text('Invoices for the day', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        if (daySales.isEmpty)
          _empty()
        else
          ...daySales.map((sale) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('Invoice ID: ${sale.id}'),
              subtitle: Text(DateFormat('hh:mm a').format(sale.date)),
              trailing: Text(
                cur.format(sale.totalAmount),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => EditInvoiceScreen(sale: sale, isViewOnly: true),
                  ),
                );
              },
            ),
          )).toList(),

        if (daySales.isEmpty && dayExpenses.isEmpty) _empty()
      ]),
    );
  }

  Widget _buildMonthly(List<Sale> sales, List<Expense> expenses){
    final cur = NumberFormat.simpleCurrency(locale: 'en_IN');
    final m = DateTime(_monthlyAnchor.year, _monthlyAnchor.month);
    final mSales = sales.where((s)=>_isSameMonth(s.date, m)).toList();
    final mExpenses = expenses.where((e)=>_isSameMonth(e.date, m)).toList();
    
    final revenue = mSales.fold(0.0, (a,s)=>a+s.totalAmount);
    final grossProfit = mSales.fold(0.0, (a,s)=>a+s.profit);
    final totalExpenses = mExpenses.fold(0.0, (a,e)=>a+e.amount);
    final netProfit = grossProfit - totalExpenses;
    
    final productStats = <String, Map<String, dynamic>>{};
    for (final sale in mSales) {
      for (final item in sale.items) {
        final productName = item.productName;
        if (productStats.containsKey(productName)) {
          productStats[productName]!['totalQuantity'] = (productStats[productName]!['totalQuantity'] as double) + item.quantity;
          productStats[productName]!['totalRevenue'] = (productStats[productName]!['totalRevenue'] as double) + item.totalAmount;
          productStats[productName]!['totalProfit'] = (productStats[productName]!['totalProfit'] as double) + item.profit;
        } else {
          productStats[productName] = {
            'totalQuantity': item.quantity,
            'totalRevenue': item.totalAmount,
            'totalProfit': item.profit,
          };
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Monthly Report for ${DateFormat.yMMM().format(_monthlyAnchor)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        _card('Total Revenue', cur.format(revenue), Icons.attach_money),
        _card('Gross Profit', cur.format(grossProfit), Icons.trending_up),
        _card('Total Expenses', cur.format(totalExpenses), Icons.money_off),
        _card('Net Profit', cur.format(netProfit), Icons.account_balance_wallet, isNet: true),
        _card('Total Invoices', '${mSales.length}', Icons.receipt_long),

        const SizedBox(height: 24),
        Text('Product Selling Statistics', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        if (productStats.isEmpty)
          _empty()
        else
          ...productStats.values.map((stats) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stats['productName'] ?? 'Unknown Product', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('Quantity Sold: ${(stats['totalQuantity'] ?? 0.0).toStringAsFixed(1)}'),
                  Text('Revenue: ${cur.format(stats['totalRevenue'] ?? 0.0)}'),
                  Text('Profit: ${cur.format(stats['totalProfit'] ?? 0.0)}', style: const TextStyle(color: Colors.green)),
                ],
              ),
            ),
          )).toList(),

        if (mSales.isEmpty && mExpenses.isEmpty) _empty()
      ]),
    );
  }

  Widget _buildYearly(List<Sale> sales, List<Expense> expenses){
    final cur = NumberFormat.simpleCurrency(locale: 'en_IN');
    final y = _yearlyAnchor.year;
    final ySales = sales.where((s)=> s.date.year==y).toList();
    final yExpenses = expenses.where((e)=> e.date.year==y).toList();
    
    final revenue = ySales.fold(0.0, (a,s)=>a+s.totalAmount);
    final grossProfit = ySales.fold(0.0, (a,s)=>a+s.profit);
    final totalExpenses = yExpenses.fold(0.0, (a,e)=>a+e.amount);
    final netProfit = grossProfit - totalExpenses;
    
    final productStats = <String, Map<String, dynamic>>{};
    for (final sale in ySales) {
      for (final item in sale.items) {
        final productName = item.productName;
        if (productStats.containsKey(productName)) {
          productStats[productName]!['totalQuantity'] = (productStats[productName]!['totalQuantity'] as double) + item.quantity;
          productStats[productName]!['totalRevenue'] = (productStats[productName]!['totalRevenue'] as double) + item.totalAmount;
          productStats[productName]!['totalProfit'] = (productStats[productName]!['totalProfit'] as double) + item.profit;
        } else {
          productStats[productName] = {
            'totalQuantity': item.quantity,
            'totalRevenue': item.totalAmount,
            'totalProfit': item.profit,
          };
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Yearly Report for ${_yearlyAnchor.year}', style: const TextStyle(fontWeight: FontWeight.bold)),
        _card('Total Revenue', cur.format(revenue), Icons.attach_money),
        _card('Gross Profit', cur.format(grossProfit), Icons.trending_up),
        _card('Total Expenses', cur.format(totalExpenses), Icons.money_off),
        _card('Net Profit', cur.format(netProfit), Icons.account_balance_wallet, isNet: true),
        _card('Total Invoices', '${ySales.length}', Icons.receipt_long),

        const SizedBox(height: 24),
        Text('Product Selling Statistics', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        if (productStats.isEmpty)
          _empty()
        else
          ...productStats.values.map((stats) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stats['productName'] ?? 'Unknown Product', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('Quantity Sold: ${(stats['totalQuantity'] ?? 0.0).toStringAsFixed(1)}'),
                  Text('Revenue: ${cur.format(stats['totalRevenue'] ?? 0.0)}'),
                  Text('Profit: ${cur.format(stats['totalProfit'] ?? 0.0)}', style: const TextStyle(color: Colors.green)),
                ],
              ),
            ),
          )).toList(),

        if (ySales.isEmpty && yExpenses.isEmpty) _empty()
      ]),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year==b.year && a.month==b.month && a.day==b.day;
  bool _isSameMonth(DateTime a, DateTime m) => a.year==m.year && a.month==m.month;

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
        initialDate: _dailyAnchor,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked != null) _updateCurrentAnchor(picked);
    } else if (_tab.index == 1 && _isAdmin) {
      final picked = await _showMonthYearPicker(
        context: context,
        initialYear: _monthlyAnchor.year,
        initialMonth: _monthlyAnchor.month,
      );
      if (picked != null) _updateCurrentAnchor(picked);
    } else if (_tab.index == 2 && _isAdmin) {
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
                initialDate: DateTime(_yearlyAnchor.year),
                selectedDate: DateTime(_yearlyAnchor.year),
                onChanged: (date) => Navigator.of(ctx).pop(date.year),
              ),
            ),
          );
        },
      );
      if (selected != null) _updateCurrentAnchor(DateTime(selected, 1, 1));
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
