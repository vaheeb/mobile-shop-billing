import 'package:hive/hive.dart';
import 'enums.dart';

part 'account_model.g.dart';

@HiveType(typeId: 2)
class AccountModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  AccountType type;
  @HiveField(3)
  double balance;
  @HiveField(4)
  double? limit;
  @HiveField(5)
  int? statementDay;
  @HiveField(6)
  int? dueDay;

  AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.limit,
    this.statementDay,
    this.dueDay,
  });

  factory AccountModel.fromJson(Map<String, dynamic> json) => AccountModel(
    id: json['id'] as String,
    name: json['name'] as String,
    type: AccountType.values.byName(json['type'] as String),
    balance: (json['balance'] as num).toDouble(),
    limit: json['credit_limit'] != null ? (json['credit_limit'] as num).toDouble() : null,
    statementDay: json['statement_day'] != null ? (json['statement_day'] as num).toInt() : null,
    dueDay: json['due_day'] != null ? (json['due_day'] as num).toInt() : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'balance': balance,
    'credit_limit': limit,
    'statement_day': statementDay,
    'due_day': dueDay,
  };
}

