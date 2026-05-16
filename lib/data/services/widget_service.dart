import 'package:home_widget/home_widget.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/main.dart';

class WidgetService {
  static const _androidWidgetName = 'ExpenseWidgetProvider';

  static Future<void> updateWidgets() async {
    try {
      final settings = Hive.box('settings');
      final email = settings.get('currentUserEmail') as String?;
      if (email == null) return;

      final prefix = userPrefix(email);
      final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      final txnBoxName = 'txn_${prefix}_$activeId';

      if (!Hive.isBoxOpen(txnBoxName)) return;
      final txnBox = Hive.box<TransactionModel>(txnBoxName);
      final transactions = txnBox.values.toList();

      final now = DateTime.now();
      double monthlyIncome = 0;
      double monthlyExpense = 0;

      for (var tx in transactions) {
        if (tx.date.month == now.month && tx.date.year == now.year) {
          if (tx.type == TransactionType.income) monthlyIncome += tx.amount;
          if (tx.type == TransactionType.expense) monthlyExpense += tx.amount;
        }
      }

      final currency = settings.get('currency', defaultValue: '\u20B9') as String;
      final balance = monthlyIncome - monthlyExpense;

      await HomeWidget.saveWidgetData<String>('currency', currency);
      await HomeWidget.saveWidgetData<String>('monthly_income', monthlyIncome.toStringAsFixed(2));
      await HomeWidget.saveWidgetData<String>('monthly_expense', monthlyExpense.toStringAsFixed(2));
      await HomeWidget.saveWidgetData<String>('monthly_balance', balance.toStringAsFixed(2));
      await HomeWidget.saveWidgetData<String>('month_name', _monthName(now.month));

      await HomeWidget.updateWidget(androidName: _androidWidgetName);
    } catch (e) {
      // Silently fail — widget updates are non-critical
    }
  }

  static String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}
