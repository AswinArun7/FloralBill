import 'package:flutter/material.dart';
import '../archive/expenses/add_expense_screen.dart';
import '../archive/expenses/expenses_list_screen.dart';
import '../archive/payroll/add_employee_screen.dart';
import '../archive/payroll/daily_wage_screen.dart';
import '../archive/payroll/monthly_salary_screen.dart';
import '../archive/backup_restore_screen.dart';
import '../archive/change_password_screen.dart'; // Import the new screen
import '../archive/customer_lookup_screen.dart'; // Import CustomerLookupScreen

class ArchiveTab extends StatelessWidget {
  const ArchiveTab({Key? key}) : super(key: key);

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Expenses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('Record Daily Expense'),
            onTap: () => _navigate(context, const AddExpenseScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.list),
            title: const Text('View Expense List'),
            onTap: () => _navigate(context, const ExpensesListScreen()),
          ),
          const Divider(),
          const Text('Payroll', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('Add Employee'),
            onTap: () => _navigate(context, const AddEmployeeScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.event_available),
            title: const Text('Pay Daily Wage'),
            onTap: () => _navigate(context, const DailyWageScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.payments),
            title: const Text('Pay Monthly Salary'),
            onTap: () => _navigate(context, const MonthlySalaryScreen()),
          ),
          // Removed separate Payroll Report in favor of unified Expense List with filters
          const Divider(),
          const Text('Backup & Restore', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Restore Data'),
            onTap: () => _navigate(context, const BackupRestoreScreen()),
          ),
          const Divider(),
          const Text('Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change Password'),
            onTap: () => _navigate(context, const ChangePasswordScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Customer Lookup'),
            onTap: () => _navigate(context, const CustomerLookupScreen()),
          ),
        ],
      ),
    );
  }
}
