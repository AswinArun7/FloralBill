import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:hive/hive.dart';

import '../../models/models.dart';
import '../../services/boxes.dart';

class BackupRestoreScreen extends StatelessWidget {
  const BackupRestoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: const BackupRestoreTab(),
    );
  }
}

class BackupRestoreTab extends StatefulWidget {
  const BackupRestoreTab({super.key});

  @override
  State<BackupRestoreTab> createState() => _BackupRestoreTabState();
}

class _BackupRestoreTabState extends State<BackupRestoreTab> {
  bool _isBackingUp = false;
  bool _isRestoring = false;
  List<FileSystemEntity> _recentBackups = [];

  @override
  void initState() {
    super.initState();
    _loadRecentBackups();
  }

  Future<Directory> _ensureBackupDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${dir.path}/backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  Future<void> _loadRecentBackups() async {
    final backupDir = await _ensureBackupDir();
    final entries = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList()
      ..sort((a, b) => (b.statSync().modified).compareTo(a.statSync().modified));
    setState(() {
      _recentBackups = entries.take(5).toList();
    });
  }

  Future<void> _backupNow() async {
    if (_isBackingUp) return;
    setState(() => _isBackingUp = true);
    try {
      final backupDir = await _ensureBackupDir();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${backupDir.path}/floral_backup_$timestamp.json');

      final payload = await _exportAllBoxesToJson();
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));

      if (!mounted) return;
      await _loadRecentBackups();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup created successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<void> _restoreFromFile([File? selected]) async {
    if (_isRestoring) return;
    setState(() => _isRestoring = true);
    try {
      File file = selected ?? await _pickBackupFile();
      if (!await file.exists()) {
        throw 'File not found';
      }
      final content = await file.readAsString();
      final data = jsonDecode(content) as Map<String, dynamic>;
      await _importAllBoxesFromJson(data);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restore completed')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<File> _pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.isEmpty || result.files.first.path == null) {
      throw 'No file selected';
    }
    return File(result.files.first.path!);
  }

  Future<Map<String, dynamic>> _exportAllBoxesToJson() async {
    final usersBox = Hive.box<User>(Boxes.users);
    final productsBox = Hive.box<Product>(Boxes.products);
    final salesBox = Hive.box<Sale>(Boxes.sales);
    final expensesBox = Hive.box<Expense>(Boxes.expenses);
    final employeesBox = Hive.box<Employee>(Boxes.employees);

    return {
      'meta': {
        'app': 'floral_billing_refined',
        'version': '0.2.0',
        'exportedAt': DateTime.now().toIso8601String(),
      },
      'users': usersBox.values
          .map((u) => {
                'id': u.id,
                'username': u.username,
                'password': u.password,
                'userType': u.userType.name,
              })
          .toList(),
      'products': productsBox.values
          .map((p) => {
                'id': p.id,
                'name': p.name,
                'sellingPrice': p.sellingPrice,
                'costPrice': p.costPrice,
                'stock': p.stock,
                'unit': p.unit.name,
                'category': p.category,
                'subCategory': p.subCategory,
                'active': p.active,
              })
          .toList(),
      'sales': salesBox.values
          .map((s) => {
                'id': s.id,
                'date': s.date.toIso8601String(),
                'items': s.items
                    .map((it) => {
                          'productId': it.productId,
                          'qty': it.qty,
                          'sellingPrice': it.sellingPrice,
                          'costPrice': it.costPrice,
                          'subtotal': it.subtotal,
                          'unitLabel': it.unitLabel,
                        })
                    .toList(),
                'totalAmount': s.totalAmount,
                'totalCost': s.totalCost,
                'profit': s.profit,
                'payment': s.payment.name,
                'customerName': s.customerName,
                'customerPhone': s.customerPhone,
                'userId': s.userId,
              })
          .toList(),
      'expenses': expensesBox.values
          .map((e) => {
                'id': e.id,
                'date': e.date.toIso8601String(),
                'category': e.category,
                'amount': e.amount,
                'description': e.description,
              })
          .toList(),
      'employees': employeesBox.values
          .map((e) => {
                'id': e.id,
                'name': e.name,
                'type': e.type,
                'wage': e.wage,
                'attendance': e.attendance,
                'salaryPaid': e.salaryPaid,
              })
          .toList(),
    };
  }

  Future<void> _importAllBoxesFromJson(Map<String, dynamic> data) async {
    final usersBox = Hive.box<User>(Boxes.users);
    final productsBox = Hive.box<Product>(Boxes.products);
    final salesBox = Hive.box<Sale>(Boxes.sales);
    final expensesBox = Hive.box<Expense>(Boxes.expenses);
    final employeesBox = Hive.box<Employee>(Boxes.employees);

    await usersBox.clear();
    await productsBox.clear();
    await salesBox.clear();
    await expensesBox.clear();
    await employeesBox.clear();

    for (final u in (data['users'] as List? ?? const [])) {
      final user = User()
        ..id = u['id'] as String
        ..username = u['username'] as String
        ..password = u['password'] as String
        ..userType = (u['userType'] as String) == 'admin' ? UserType.admin : UserType.worker;
      await usersBox.put(user.id, user);
    }

    for (final p in (data['products'] as List? ?? const [])) {
      final product = Product()
        ..id = p['id'] as String
        ..name = p['name'] as String
        ..sellingPrice = (p['sellingPrice'] as num).toDouble()
        ..costPrice = (p['costPrice'] as num).toDouble()
        ..stock = (p['stock'] as num).toDouble()
        ..unit = (p['unit'] as String) == 'kg' ? UnitType.kg : UnitType.pcs
        ..category = p['category'] as String
        ..subCategory = p['subCategory'] as String
        ..active = p['active'] as bool;
      await productsBox.put(product.id, product);
    }

    for (final s in (data['sales'] as List? ?? const [])) {
      final sale = Sale()
        ..id = s['id'] as String
        ..date = DateTime.parse(s['date'] as String)
        ..items = ((s['items'] as List?) ?? const [])
            .map((it) => SaleItem()
              ..productId = it['productId'] as String
              ..qty = (it['qty'] as num).toDouble()
              ..sellingPrice = (it['sellingPrice'] as num).toDouble()
              ..costPrice = (it['costPrice'] as num).toDouble()
              ..subtotal = (it['subtotal'] as num).toDouble()
              ..unitLabel = it['unitLabel'] as String)
            .toList()
        ..totalAmount = (s['totalAmount'] as num).toDouble()
        ..totalCost = (s['totalCost'] as num).toDouble()
        ..profit = (s['profit'] as num).toDouble()
        ..payment = switch (s['payment'] as String) {
          'card' => PaymentMethod.card,
          'upi' => PaymentMethod.upi,
          _ => PaymentMethod.cash,
        }
        ..customerName = s['customerName'] as String? ?? ''
        ..customerPhone = s['customerPhone'] as String? ?? ''
        ..userId = s['userId'] as String? ?? '';
      await salesBox.put(sale.id, sale);
    }

    for (final e in (data['expenses'] as List? ?? const [])) {
      final expense = Expense(
        id: e['id'] as String,
        date: DateTime.parse(e['date'] as String),
        category: e['category'] as String,
        amount: (e['amount'] as num).toDouble(),
        description: e['description'] as String? ?? '',
      );
      await expensesBox.put(expense.id, expense);
    }

    for (final emp in (data['employees'] as List? ?? const [])) {
      final employee = Employee(
        id: emp['id'] as String,
        name: emp['name'] as String,
        type: emp['type'] as String,
        wage: (emp['wage'] as num).toDouble(),
        attendance: (emp['attendance'] as num?)?.toInt() ?? 0,
        salaryPaid: emp['salaryPaid'] as bool? ?? false,
      );
      await employeesBox.put(employee.id, employee);
    }
  }

  String _formatSize(File f) {
    final bytes = f.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _loadRecentBackups(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Backup Operations', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isBackingUp ? null : _backupNow,
                        icon: _isBackingUp
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.cloud_upload),
                        label: Text(_isBackingUp ? 'Backing Up...' : 'Backup Now'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isRestoring ? null : () => _restoreFromFile(),
                        icon: _isRestoring
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.restore),
                        label: Text(_isRestoring ? 'Restoring...' : 'Restore From File'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recent Backups', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_recentBackups.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.backup_outlined, size: 48, color: Colors.grey.shade400),
                            const SizedBox(width: 12),
                            Text('No backups yet', style: TextStyle(color: Colors.grey.shade600)),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _recentBackups.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final f = _recentBackups[index] as File;
                          final stat = f.statSync();
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: ListTile(
                              leading: const Icon(Icons.insert_drive_file),
                              title: Text(f.uri.pathSegments.last),
                              subtitle: Text('${DateFormat('MMM dd, yyyy HH:mm').format(stat.modified)} • ${_formatSize(f)}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.restore),
                                onPressed: _isRestoring ? null : () => _restoreFromFile(f),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


