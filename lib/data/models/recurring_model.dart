import 'package:flutter/material.dart' show TimeOfDay;
import 'package:hive/hive.dart';
import 'enums.dart';

part 'recurring_model.g.dart';

@HiveType(typeId: 10)
enum RecurrenceFrequency {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
  @HiveField(2)
  biweekly,
  @HiveField(3)
  monthly,
  @HiveField(4)
  custom,
}

@HiveType(typeId: 11)
enum RecurrenceMode {
  @HiveField(0)
  auto,
  @HiveField(1)
  smart,
}

@HiveType(typeId: 9)
class RecurringTransactionModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  double amount;
  @HiveField(3)
  final TransactionType type;
  @HiveField(4)
  String categoryId;
  @HiveField(5)
  String accountId;
  @HiveField(6)
  RecurrenceFrequency frequency;
  @HiveField(7)
  int? customDays;
  @HiveField(8)
  DateTime nextDueDate;
  @HiveField(9)
  DateTime? endDate;
  @HiveField(10)
  bool isActive;
  @HiveField(11)
  RecurrenceMode mode;
  @HiveField(12)
  String? note;
  @HiveField(13)
  final DateTime createdAt;

  /// Optional time of day stored as minutes since midnight (0–1439).
  /// null means "any time / no specific time".
  @HiveField(14)
  int? dueTimeMinutes;

  RecurringTransactionModel({
    required this.id,
    required this.name,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    required this.frequency,
    this.customDays,
    required this.nextDueDate,
    this.endDate,
    this.isActive = true,
    this.mode = RecurrenceMode.smart,
    this.note,
    required this.createdAt,
    this.dueTimeMinutes,
  });

  /// Helper to get TimeOfDay from dueTimeMinutes
  TimeOfDay? get dueTime =>
      dueTimeMinutes != null ? TimeOfDay(hour: dueTimeMinutes! ~/ 60, minute: dueTimeMinutes! % 60) : null;

  /// Helper to format the time nicely
  String? get dueTimeLabel {
    if (dueTimeMinutes == null) return null;
    final h = dueTimeMinutes! ~/ 60;
    final m = dueTimeMinutes! % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${hour12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  /// Advance nextDueDate to the next occurrence
  DateTime getNextOccurrence() {
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return nextDueDate.add(const Duration(days: 1));
      case RecurrenceFrequency.weekly:
        return nextDueDate.add(const Duration(days: 7));
      case RecurrenceFrequency.biweekly:
        return nextDueDate.add(const Duration(days: 14));
      case RecurrenceFrequency.monthly:
        return DateTime(nextDueDate.year, nextDueDate.month + 1, nextDueDate.day);
      case RecurrenceFrequency.custom:
        return nextDueDate.add(Duration(days: customDays ?? 1));
    }
  }

  String get frequencyLabel {
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return 'Daily';
      case RecurrenceFrequency.weekly:
        return 'Weekly';
      case RecurrenceFrequency.biweekly:
        return 'Bi-weekly';
      case RecurrenceFrequency.monthly:
        return 'Monthly';
      case RecurrenceFrequency.custom:
        return 'Every ${customDays ?? 1} days';
    }
  }

  factory RecurringTransactionModel.fromJson(Map<String, dynamic> json) => RecurringTransactionModel(
    id: json['id'] as String,
    name: json['name'] as String,
    amount: (json['amount'] as num).toDouble(),
    type: TransactionType.values.byName(json['type'] as String),
    categoryId: json['category_id'] as String,
    accountId: json['account_id'] as String,
    frequency: RecurrenceFrequency.values.byName(json['frequency'] as String),
    customDays: json['custom_days'] != null ? (json['custom_days'] as num).toInt() : null,
    nextDueDate: DateTime.parse(json['next_due_date'] as String),
    endDate: json['end_date'] != null ? DateTime.parse(json['end_date'] as String) : null,
    isActive: (json['is_active'] as int) == 1,
    mode: RecurrenceMode.values.byName(json['mode'] as String),
    note: json['note'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    dueTimeMinutes: json['due_time_minutes'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'type': type.name,
    'category_id': categoryId,
    'account_id': accountId,
    'frequency': frequency.name,
    'custom_days': customDays,
    'next_due_date': nextDueDate.toIso8601String(),
    'end_date': endDate?.toIso8601String(),
    'is_active': isActive ? 1 : 0,
    'mode': mode.name,
    'note': note,
    'created_at': createdAt.toIso8601String(),
    'due_time_minutes': dueTimeMinutes,
  };
}
