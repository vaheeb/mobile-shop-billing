import 'package:hive/hive.dart';

part 'debt_model.g.dart';

@HiveType(typeId: 7)
enum DebtType {
  @HiveField(0)
  owedToMe, // Someone owes me (Lent)
  @HiveField(1)
  owedByMe, // I owe someone (Borrowed)
}

@HiveType(typeId: 6)
class DebtModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String personName;
  @HiveField(2)
  double amount;
  @HiveField(3)
  final DebtType type;
  @HiveField(4)
  final DateTime date;
  @HiveField(5)
  bool isPaid;

  /// Account linked to this debt (money goes out when lending, comes in when borrowing).
  /// null for old entries created before this feature.
  @HiveField(6)
  String? accountId;

  DebtModel({
    required this.id,
    required this.personName,
    required this.amount,
    required this.type,
    required this.date,
    this.isPaid = false,
    this.accountId,
  });

  factory DebtModel.fromJson(Map<String, dynamic> json) => DebtModel(
    id: json['id'] as String,
    personName: json['person_name'] as String,
    amount: (json['amount'] as num).toDouble(),
    type: DebtType.values.byName(json['type'] as String),
    date: DateTime.parse(json['date'] as String),
    isPaid: (json['is_paid'] as int) == 1,
    accountId: json['account_id'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'person_name': personName,
    'amount': amount,
    'type': type.name,
    'date': date.toIso8601String(),
    'is_paid': isPaid ? 1 : 0,
    'account_id': accountId,
  };
}
