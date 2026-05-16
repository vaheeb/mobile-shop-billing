import 'package:hive/hive.dart';

part 'budget_model.g.dart';

@HiveType(typeId: 5)
class BudgetModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String categoryId;
  @HiveField(2)
  final double limitAmount;
  @HiveField(3)
  final DateTime month; // DateTime at the start of the month

  BudgetModel({
    required this.id,
    required this.categoryId,
    required this.limitAmount,
    required this.month,
  });

  factory BudgetModel.fromJson(Map<String, dynamic> json) => BudgetModel(
    id: json['id'] as String,
    categoryId: json['category_id'] as String,
    limitAmount: (json['limit_amount'] as num).toDouble(),
    month: DateTime.parse(json['month'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category_id': categoryId,
    'limit_amount': limitAmount,
    'month': month.toIso8601String(),
  };
}

