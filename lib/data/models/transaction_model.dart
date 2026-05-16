import 'package:hive/hive.dart';
import 'enums.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: 4)
class TransactionModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final double amount;
  @HiveField(2)
  final TransactionType type;
  @HiveField(3)
  final String categoryId;
  @HiveField(4)
  final String accountId;
  @HiveField(5)
  final String? toAccountId; // For transfers
  @HiveField(6)
  final DateTime date;
  @HiveField(7)
  final String? note;

  TransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    this.toAccountId,
    required this.date,
    this.note,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) => TransactionModel(
    id: json['id'] as String,
    amount: (json['amount'] as num).toDouble(),
    type: TransactionType.values.byName(json['type'] as String),
    categoryId: json['category_id'] as String,
    accountId: json['account_id'] as String,
    toAccountId: json['to_account_id'] as String?,
    date: DateTime.parse(json['date'] as String),
    note: json['note'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'type': type.name,
    'category_id': categoryId,
    'account_id': accountId,
    'to_account_id': toAccountId,
    'date': date.toIso8601String(),
    'note': note,
  };
}

