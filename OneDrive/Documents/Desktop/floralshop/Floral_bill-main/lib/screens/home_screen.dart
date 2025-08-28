import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'tabs/billing_tab.dart';
import 'tabs/products_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/archive_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  late AuthService _authService; // Declare AuthService

  @override
  void initState() {
    super.initState();
    _authService = context.read<AuthService>(); // Initialize AuthService
  }
  void _showHelpFaqDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Help & FAQ'),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showHelpDialog();
                },
                child: const Text('Help'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showFaqDialog();
                },
                child: const Text('FAQ'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('Help'),
        content: Text('For assistance, contact support or refer to the FAQ.'),
      ),
    );
  }

  void _showFaqDialog() {
    showDialog(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('FAQ'),
        content: Text('Frequently Asked Questions will appear here.'),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _authService.isAdmin;

    final List<Widget> tabs = isAdmin
        ? const [BillingTab(), ProductsTab(), ReportsTab(), ArchiveTab()]
        : const [BillingTab(), ProductsTab(), ReportsTab()];

    final List<String> labels = isAdmin
        ? ['Billing', 'Products', 'Reports', 'Archive']
        : ['Billing', 'Products', 'Reports'];

    final List<IconData> icons = isAdmin
        ? [Icons.receipt_long, Icons.local_florist, Icons.bar_chart, Icons.settings]
        : [Icons.receipt_long, Icons.local_florist, Icons.bar_chart];

    // Ensure _index is within bounds for worker
    if (!isAdmin && _index >= tabs.length) {
      _index = 0; // Default to Billing tab for worker if current index is out of bounds
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(labels[_index]),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'help_faq') {
                _showHelpFaqDialog();
              } else if (value == 'logout') {
                context.read<AuthService>().logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'help_faq', child: Text('Help & FAQ')),
              PopupMenuItem<String>(value: 'logout', child: Text('Logout')),
            ],
          )
        ],
      ),
      body: tabs[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i)=>setState(()=>_index=i),
        destinations: [for (var i=0;i<labels.length;i++) NavigationDestination(icon: Icon(icons[i]), label: labels[i])],
      ),
    );
  }
}
