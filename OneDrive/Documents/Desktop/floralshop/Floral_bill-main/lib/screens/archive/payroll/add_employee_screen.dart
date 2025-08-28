import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../models/employee.dart';
import '../../../services/boxes.dart';

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({Key? key}) : super(key: key);

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _wageController = TextEditingController();
  String _employeeType = 'Daily Wage';

  @override
  void dispose() {
    _nameController.dispose();
    _wageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Employees')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Employee Name'),
                    validator: (value) => value!.isEmpty ? 'Enter employee name' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _employeeType,
                    items: const ['Daily Wage', 'Monthly Salary']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (value) => setState(() => _employeeType = value!),
                    decoration: const InputDecoration(labelText: 'Employee Type'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _wageController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Wage/Salary'),
                    validator: (value) => value!.isEmpty ? 'Enter wage/salary' : null,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.person_add),
                      label: const Text('Add Employee'),
                      onPressed: _addEmployee,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(Icons.people_alt),
                SizedBox(width: 8),
                Text('Employee List', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: Hive.box<Employee>(Boxes.employees).listenable(),
                builder: (context, Box<Employee> box, _) {
                  final employees = box.values.toList()
                    ..sort((a, b) => a.name.compareTo(b.name));
                  if (employees.isEmpty) {
                    return const Center(child: Text('No employees yet'));
                  }
                  return ListView.builder(
                    itemCount: employees.length,
                    itemBuilder: (context, index) {
                      final e = employees[index];
                      return ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(e.name),
                        subtitle: Text('${e.type == 'daily' ? 'Daily' : 'Monthly'} • ₹${e.wage.toStringAsFixed(2)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editEmployee(e),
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
    );
  }

  Future<void> _addEmployee() async {
    if (!_formKey.currentState!.validate()) return;
    final id = const Uuid().v4();
    final employee = Employee(
      id: id,
      name: _nameController.text.trim(),
      type: _employeeType == 'Daily Wage' ? 'daily' : 'monthly',
      wage: double.tryParse(_wageController.text.trim()) ?? 0,
    );
    final box = Hive.box<Employee>(Boxes.employees);
    await box.put(employee.id, employee);
    _nameController.clear();
    _wageController.clear();
    setState(() => _employeeType = 'Daily Wage');
  }

  Future<void> _editEmployee(Employee e) async {
    String type = e.type == 'daily' ? 'Daily Wage' : 'Monthly Salary';
    final controller = TextEditingController(text: e.wage.toStringAsFixed(2));
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Edit Employee'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: type,
                    items: const ['Daily Wage', 'Monthly Salary']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => type = v!),
                    decoration: const InputDecoration(labelText: 'Type'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Wage/Salary'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    e.type = type == 'Daily Wage' ? 'daily' : 'monthly';
                    final w = double.tryParse(controller.text.trim());
                    if (w != null) e.wage = w;
                    await e.save();
                    if (mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
