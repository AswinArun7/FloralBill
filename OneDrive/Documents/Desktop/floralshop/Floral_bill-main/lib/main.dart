import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart' as pp;

import 'models/models.dart';
import 'services/boxes.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    await Hive.initFlutter();
  } else {
    final dir = await pp.getApplicationDocumentsDirectory();
    await Hive.initFlutter(dir.path);
  }

  Hive.registerAdapter(UserAdapter());
  Hive.registerAdapter(UserTypeAdapter());
  Hive.registerAdapter(UnitTypeAdapter());
  Hive.registerAdapter(ProductAdapter());
  Hive.registerAdapter(PaymentMethodAdapter());
  Hive.registerAdapter(SaleItemAdapter());
  Hive.registerAdapter(SaleAdapter());
  Hive.registerAdapter(ExpenseAdapter()); // typeId 8
  Hive.registerAdapter(EmployeeAdapter()); // typeId 9

  await Hive.openBox<User>(Boxes.users);
  await Hive.openBox<Product>(Boxes.products);
  await Hive.openBox<Sale>(Boxes.sales);
  await Hive.openBox<Expense>(Boxes.expenses);
  await Hive.openBox<Employee>(Boxes.employees);
  await Hive.openBox('session');


  final auth = AuthService();
  await auth.ensureSeedUsers();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ ChangeNotifierProvider(create: (_)=>AuthService()..restoreSessionIfAny()) ],
      child: MaterialApp(
        title: 'Floral Billing',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          useMaterial3: true,
        ),
        debugShowCheckedModeBanner: false,
        home: Consumer<AuthService>(
          builder: (_, auth, __) => auth.currentUser==null ? const LoginScreen() : const HomeScreen(),
        ),
      ),
    );
  }
}
