import 'package:hive/hive.dart';

part 'employee.g.dart';

@HiveType(typeId: 9)
class Employee extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  String type; // 'daily' or 'monthly'
  @HiveField(3)
  double wage;
  @HiveField(4)
  int attendance; // For daily wages
  @HiveField(5)
  bool salaryPaid; // For monthly salary

  Employee({
    required this.id,
    required this.name,
    required this.type,
    required this.wage,
    this.attendance = 0,
    this.salaryPaid = false,
  });
}
