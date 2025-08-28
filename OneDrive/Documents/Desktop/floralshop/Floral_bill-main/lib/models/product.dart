import 'package:hive/hive.dart';
part 'product.g.dart';

@HiveType(typeId: 3)
enum UnitType {
  @HiveField(0) pcs,
  @HiveField(1) kg,
}

@HiveType(typeId: 4)
class Product extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String name;
  @HiveField(2) double sellingPrice = 0;   // customer price
  @HiveField(3) double costPrice = 0;      // purchase price
  @HiveField(4) double stock = 0;
  @HiveField(5) UnitType unit = UnitType.pcs;
  @HiveField(6) String category = 'General';
  @HiveField(7) String subCategory = '';
  @HiveField(8) bool active = true;
}
