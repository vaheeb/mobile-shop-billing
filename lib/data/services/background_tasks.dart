import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/budget_model.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/notification_model.dart';
import 'package:money_management/data/services/notification_service.dart';
import 'package:money_management/data/services/backup_service.dart';
import 'package:money_management/data/services/in_app_notification_manager.dart';

const String backupReminderTask = 'backup_reminder';
const String entryReminderTask = 'entry_reminder';
const String spendingInsightTask = 'spending_insight';
const String recurringCheckTask = 'recurring_check';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await _initHiveIfNeeded();

      final settings = Hive.box('settings');
      final notificationsEnabled = settings.get('notificationsEnabled', defaultValue: true) as bool;
      if (!notificationsEnabled) return Future.value(true);

      await NotificationService.init();

      switch (task) {
        case backupReminderTask:
          await _handleBackupReminder(settings);
          break;
        case entryReminderTask:
          await _handleEntryReminder();
          break;
        case spendingInsightTask:
          await _handleSpendingInsight(settings);
          break;
        case recurringCheckTask:
          await _handleRecurringCheck(settings);
          break;
      }
    } catch (e) {
      debugPrint('Background task error ($task): $e');
    }
    return Future.value(true);
  });
}

Future<void> _initHiveIfNeeded() async {
  try {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(AccountTypeAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(TransactionTypeAdapter());
    if (!Hive.isAdapterRegistered(7)) Hive.registerAdapter(DebtTypeAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(CategoryModelAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(AccountModelAdapter());
    if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(TransactionModelAdapter());
    if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(BudgetModelAdapter());
    if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(DebtModelAdapter());
    if (!Hive.isAdapterRegistered(8)) Hive.registerAdapter(WorkspaceModelAdapter());
    if (!Hive.isAdapterRegistered(9)) Hive.registerAdapter(RecurringTransactionModelAdapter());
    if (!Hive.isAdapterRegistered(10)) Hive.registerAdapter(RecurrenceFrequencyAdapter());
    if (!Hive.isAdapterRegistered(11)) Hive.registerAdapter(RecurrenceModeAdapter());
    if (!Hive.isAdapterRegistered(12)) Hive.registerAdapter(InAppNotificationModelAdapter());
    if (!Hive.isAdapterRegistered(13)) Hive.registerAdapter(NotificationTypeAdapter());

    if (!Hive.isBoxOpen('settings')) await Hive.openBox('settings');

    // Open notification box so InAppNotificationManager can write in background
    final settings = Hive.box('settings');
    final email = settings.get('currentUserEmail') as String?;
    if (email != null) {
      final prefix = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      final ntfBox = 'ntf_${prefix}_$activeId';
      if (!Hive.isBoxOpen(ntfBox)) {
        await Hive.openBox<InAppNotificationModel>(ntfBox);
      }
    }
  } catch (_) {}
}

/// Derive a deterministic delay (0–59 minutes) from the user's email.
/// This spreads backups across a 1-hour window so not all 500 users
/// hit the server at the same moment.
Duration _userStaggerDelay(String email) {
  final hash = email.toLowerCase().hashCode.abs();
  final minutes = hash % 60; // 0–59 minutes
  return Duration(minutes: minutes);
}

Future<void> _handleBackupReminder(Box settings) async {
  final email = settings.get('currentUserEmail') as String?;
  final userName = settings.get('userName') as String?;
  if (email == null || userName == null) return;

  // Check backup frequency setting (default: 1 day)
  final backupFrequencyDays = settings.get('backupFrequencyDays', defaultValue: 1) as int;
  if (backupFrequencyDays == 0) return; // Auto-backup disabled

  final lastBackup = settings.get('lastBackupAt') as String?;
  if (lastBackup != null) {
    final dt = DateTime.tryParse(lastBackup);
    if (dt != null) {
      final daysSince = DateTime.now().difference(dt).inDays;
      if (daysSince < backupFrequencyDays) return; // Not due yet
    }
  }

  // Stagger: wait a per-user delay so backups don't all hit the DB at once
  final delay = _userStaggerDelay(email);
  debugPrint('Backup stagger: waiting ${delay.inMinutes}m for $email');
  await Future.delayed(delay);

  // Auto-backup silently
  try {
    await Hive.initFlutter();
    // Register adapters if needed (background isolate)
    if (!Hive.isAdapterRegistered(8)) Hive.registerAdapter(WorkspaceModelAdapter());

    final prefix = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final wsBoxName = 'ws_$prefix';
    if (!Hive.isBoxOpen(wsBoxName)) {
      await Hive.openBox<WorkspaceModel>(wsBoxName);
    }

    await BackupService.performBackup(email, userName);

    await InAppNotificationManager.create(
      title: 'Backup Complete',
      body: 'Your financial data has been backed up to the cloud.',
      type: NotificationType.success,
      osNotificationId: 100,
    );
  } catch (_) {
    await InAppNotificationManager.create(
      title: 'Backup Reminder',
      body: 'Auto-backup failed. Open the app to backup manually.',
      type: NotificationType.warning,
      osNotificationId: 100,
    );
  }
}

Future<void> _handleEntryReminder() async {
  final hour = DateTime.now().hour;
  if (hour < 8 || hour > 22) return; // Only between 8 AM and 10 PM

  final messages = [
    'Did you forget to log an expense? Keep your records up to date!',
    'Any spending today? Add it now so you don\'t forget!',
    'Quick reminder: Log your transactions to stay on top of your budget.',
    'Bought something today? Add it to your expense tracker!',
  ];
  final message = messages[DateTime.now().minute % messages.length];

  await InAppNotificationManager.create(
    title: 'Track Your Spending',
    body: message,
    type: NotificationType.info,
    osNotificationId: 200,
  );
}

Future<void> _handleSpendingInsight(Box settings) async {
  try {
    final email = settings.get('currentUserEmail') as String?;
    if (email == null) return;
    final prefix = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
    final currency = settings.get('currency', defaultValue: '₹') as String;

    // Open boxes if needed
    final txnBox = 'txn_${prefix}_$activeId';
    final catBox = 'cat_${prefix}_$activeId';
    if (!Hive.isBoxOpen(txnBox)) {
      await Hive.openBox<TransactionModel>(txnBox);
    }
    if (!Hive.isBoxOpen(catBox)) {
      await Hive.openBox<CategoryModel>(catBox);
    }

    final transactions = Hive.box<TransactionModel>(txnBox).values.toList();
    final categories = Hive.box<CategoryModel>(catBox).values.toList();

    // Filter this month's expenses
    final now = DateTime.now();
    final monthExpenses = transactions.where((t) =>
      t.type == TransactionType.expense &&
      t.date.year == now.year &&
      t.date.month == now.month
    ).toList();

    if (monthExpenses.isEmpty) return;

    // Group by category
    final Map<String, double> categoryTotals = {};
    for (final t in monthExpenses) {
      categoryTotals[t.categoryId] = (categoryTotals[t.categoryId] ?? 0) + t.amount;
    }

    // Find top category
    final topEntry = categoryTotals.entries.reduce((a, b) => a.value > b.value ? a : b);
    final topCategory = categories.where((c) => c.id == topEntry.key).firstOrNull;
    final categoryName = topCategory?.name ?? 'Unknown';
    final amount = topEntry.value.toStringAsFixed(0);

    await InAppNotificationManager.create(
      type: NotificationType.info,
      osNotificationId: 300,
      title: 'Spending Insight',
      body: 'You\'ve spent $currency$amount on $categoryName this month — your top category!',
    );
  } catch (e) {
    debugPrint('Spending insight error: $e');
  }
}

Future<void> _handleRecurringCheck(Box settings) async {
  try {
    final email = settings.get('currentUserEmail') as String?;
    if (email == null) return;
    final prefix = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
    final currency = settings.get('currency', defaultValue: '₹') as String;

    final recBoxName = 'rec_${prefix}_$activeId';
    if (!Hive.isBoxOpen(recBoxName)) {
      await Hive.openBox<RecurringTransactionModel>(recBoxName);
    }

    final recBox = Hive.box<RecurringTransactionModel>(recBoxName);
    final now = DateTime.now();

    for (final entry in recBox.values.where((r) => r.isActive)) {
      // Build the full due DateTime including optional time
      DateTime dueDateTime = entry.nextDueDate;
      if (entry.dueTimeMinutes != null) {
        dueDateTime = DateTime(
          entry.nextDueDate.year,
          entry.nextDueDate.month,
          entry.nextDueDate.day,
          entry.dueTimeMinutes! ~/ 60,
          entry.dueTimeMinutes! % 60,
        );
      }
      if (dueDateTime.isAfter(now)) continue; // Not due yet

      if (entry.mode == RecurrenceMode.auto) {
        // Auto mode — create transaction silently
        final txnBoxName = 'txn_${prefix}_$activeId';
        final accBoxName = 'acc_${prefix}_$activeId';
        if (!Hive.isBoxOpen(txnBoxName)) {
          await Hive.openBox<TransactionModel>(txnBoxName);
        }
        if (!Hive.isBoxOpen(accBoxName)) {
          await Hive.openBox<AccountModel>(accBoxName);
        }

        final txnBox = Hive.box<TransactionModel>(txnBoxName);
        final accBox = Hive.box<AccountModel>(accBoxName);

        // Create all missed transactions up to now
        while (true) {
          // Re-check with time awareness
          DateTime loopDue = entry.nextDueDate;
          if (entry.dueTimeMinutes != null) {
            loopDue = DateTime(loopDue.year, loopDue.month, loopDue.day,
                entry.dueTimeMinutes! ~/ 60, entry.dueTimeMinutes! % 60);
          }
          if (loopDue.isAfter(now)) break;

          final txId = '${entry.id}_${entry.nextDueDate.millisecondsSinceEpoch}';

          // Skip if already processed (idempotency — foreground may have done it)
          if (txnBox.containsKey(txId)) {
            entry.nextDueDate = entry.getNextOccurrence();
            if (entry.endDate != null && entry.nextDueDate.isAfter(entry.endDate!)) {
              entry.isActive = false;
              break;
            }
            continue;
          }
          final tx = TransactionModel(
            id: txId,
            amount: entry.amount,
            type: entry.type,
            categoryId: entry.categoryId,
            accountId: entry.accountId,
            date: entry.nextDueDate,
            note: entry.note ?? entry.name,
          );
          await txnBox.put(tx.id, tx);

          // Update account balance
          final acc = accBox.get(entry.accountId);
          if (acc != null) {
            if (entry.type == TransactionType.income) {
              acc.balance += entry.amount;
            } else if (entry.type == TransactionType.expense) {
              acc.balance -= entry.amount;
            }
            await acc.save();
          }

          entry.nextDueDate = entry.getNextOccurrence();
          if (entry.endDate != null && entry.nextDueDate.isAfter(entry.endDate!)) {
            entry.isActive = false;
            break;
          }
        }
        await entry.save();

        await InAppNotificationManager.create(
          osNotificationId: 400 + entry.id.hashCode.abs() % 100,
          title: entry.type == TransactionType.income ? 'Income Added' : 'Expense Added',
          body: '${entry.name}: $currency${entry.amount.toStringAsFixed(0)} auto-added.',
          type: NotificationType.success,
        );
      } else {
        // Smart mode — send notification for user confirmation (dedup check)
        final notifiedKey = 'notified_${entry.id}_${entry.nextDueDate.millisecondsSinceEpoch}';
        if (!(settings.get(notifiedKey, defaultValue: false) as bool)) {
          await InAppNotificationManager.create(
            osNotificationId: 400 + entry.id.hashCode.abs() % 100,
            title: entry.type == TransactionType.income
                ? '${entry.name} — Income Due'
                : '${entry.name} — Payment Due',
            body: '$currency${entry.amount.toStringAsFixed(0)} is due. Open app to confirm or skip.',
            type: NotificationType.actionRequired,
            actionType: 'open_recurring',
          );
          await settings.put(notifiedKey, true);
        }
      }
    }
  } catch (e) {
    debugPrint('Recurring check error: $e');
  }
}

Future<void> registerBackgroundTasks() async {
  await Workmanager().initialize(callbackDispatcher);

  // Generate a per-install random initial delay (0–60 min) so periodic
  // task schedules are staggered across users from the very first run.
  // This prevents all 500 users' backup tasks from firing in sync.
  final settings = Hive.box('settings');
  var backupJitterMinutes = settings.get('backupJitterMinutes') as int?;
  if (backupJitterMinutes == null) {
    backupJitterMinutes = Random().nextInt(60); // 0–59 minutes
    await settings.put('backupJitterMinutes', backupJitterMinutes);
  }
  final backupInitialDelay = Duration(minutes: backupJitterMinutes);

  await Workmanager().registerPeriodicTask(
    backupReminderTask,
    backupReminderTask,
    frequency: const Duration(hours: 12),
    initialDelay: backupInitialDelay,
    constraints: Constraints(networkType: NetworkType.notRequired),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );

  await Workmanager().registerPeriodicTask(
    entryReminderTask,
    entryReminderTask,
    frequency: const Duration(hours: 4),
    constraints: Constraints(networkType: NetworkType.notRequired),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );

  await Workmanager().registerPeriodicTask(
    spendingInsightTask,
    spendingInsightTask,
    frequency: const Duration(hours: 24),
    constraints: Constraints(networkType: NetworkType.notRequired),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );

  await Workmanager().registerPeriodicTask(
    recurringCheckTask,
    recurringCheckTask,
    frequency: const Duration(hours: 1),
    constraints: Constraints(networkType: NetworkType.notRequired),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );
}
