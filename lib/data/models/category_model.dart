import 'package:hive/hive.dart';
import 'enums.dart';

part 'category_model.g.dart';

@HiveType(typeId: 3)
class CategoryModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String name;
  @HiveField(2)
  final TransactionType type;
  @HiveField(3)
  final int iconCode; // Store icon as IconData codePoint
  @HiveField(4)
  final String iconFamily; // Store icon family
  @HiveField(5)
  final bool isDefault;

  CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    this.iconFamily = 'MaterialIcons',
    this.isDefault = false,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: json['id'] as String,
    name: json['name'] as String,
    type: TransactionType.values.byName(json['type'] as String),
    iconCode: (json['icon_code'] as num).toInt(),
    iconFamily: (json['icon_family'] as String?) ?? 'MaterialIcons',
    isDefault: (json['is_default'] as int) == 1,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'icon_code': iconCode,
    'icon_family': iconFamily,
    'is_default': isDefault ? 1 : 0,
  };
}

