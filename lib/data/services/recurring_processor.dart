import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/notification_model.dart';
import 'package:money_management/data/services/in_app_notification_manager.dart';
import 'package:money_management/presentation/providers/providers.dart';

/// Foreground recurring processor — runs while the app is open.
/// Checks every 15 seconds for due recurring entries and processes them.
class RecurringProcessor {
  Timer? _timer;
  final Ref _ref;
  bool _processing = false;

  RecurringProcessor(this._ref);

  /// Start the processor — call when the app enters the main shell.
  void start() {
    // Run immediately on start
    process();
    // Then check every 15 seconds for precise time-based triggering
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => process());
    debugPrint('RecurringProcessor: started (checking every 15s)');
  }

  /// Stop the processor — call when the app is disposed.
  void stop() {
    _timer?.cancel();
    _timer = null;
    debugPrint('RecurringProcessor: stopped');
  }

  /// Trigger an immediate check — call after adding/updating a recurring entry.
  void triggerNow() {
    debugPrint('RecurringProcessor: manual trigger requested');
    process();
  }

  /// Process all due recurring entries.
  Future<void> process() async {
    // Prevent concurrent processing
    if (_processing) return;
    _processing = true;

    try {
      final recurring = _ref.read(recurringProvider);
      final now = DateTime.now();
      bool anyProcessed = false;

      debugPrint('RecurringProcessor: checking ${recurring.length} entries at ${now.toIso8601String()}');

      for (final entry in recurring) {
        if (!entry.isActive) continue;

        // Build full due DateTime including optional time
        // nextDueDate stores the DATE, dueTimeMinutes stores the TIME
        final dueDate = entry.nextDueDate;
        DateTime dueDateTime;
        if (entry.dueTimeMinutes != null) {
          dueDateTime = DateTime(
            dueDate.year,
            dueDate.month,
            dueDate.day,
            entry.dueTimeMinutes! ~/ 60,
            entry.dueTimeMinutes! % 60,
          );
        } else {
          // No time set — due at midnight (start of day)
          dueDateTime = DateTime(dueDate.year, dueDate.month, dueDate.day);
        }

        if (dueDateTime.isAfter(now)) continue; // Not due yet

        debugPrint('RecurringProcessor: "${entry.name}" is due (due=$dueDateTime, now=$now, mode=${entry.mode.name})');

        if (entry.mode == RecurrenceMode.auto) {
          await _processAuto(entry, now);
          anyProcessed = true;
        } else {
          // Smart mode — send notification if not already sent for this due date
          final sent = await _processSmart(entry);
          if (sent) anyProcessed = true;
        }
      }

      // Reload providers if any entries were processed
      if (anyProcessed) {
        _ref.read(transactionsProvider.notifier).loadTransactions();
        _ref.read(accountsProvider.notifier).loadAccounts();
        _ref.read(recurringProvider.notifier).load();
      }
    } catch (e) {
      debugPrint('RecurringProcessor error: $e');
    } finally {
      _processing = false;
    }
  }

  /// Auto mode: create transaction(s) and update balance.
  Future<void> _processAuto(RecurringTransactionModel entry, DateTime now) async {
    try {
      final txnBox = _ref.read(transactionBoxProvider);
      final accBox = _ref.read(accountBoxProvider);
      final settings = Hive.box('settings');
      final currency = settings.get('currency', defaultValue: '₹') as String;
      bool created = false;

      // Process all missed occurrences up to now
      int safeguard = 0;
      while (safeguard++ < 100) {
        // Build the precise due DateTime for this occurrence
        final dueDate = entry.nextDueDate;
        DateTime loopDue;
        if (entry.dueTimeMinutes != null) {
          loopDue = DateTime(dueDate.year, dueDate.month, dueDate.day,
              entry.dueTimeMinutes! ~/ 60, entry.dueTimeMinutes! % 60);
        } else {
          loopDue = DateTime(dueDate.year, dueDate.month, dueDate.day);
        }
        if (loopDue.isAfter(now)) break;

        // Use a normalized date key for idempotency (date-only ms to avoid time drift)
        final normalizedMs = DateTime(dueDate.year, dueDate.month, dueDate.day).millisecondsSinceEpoch;
        final txId = '${entry.id}_$normalizedMs';

        // Skip if already processed (idempotency check)
        if (txnBox.containsKey(txId)) {
          debugPrint('RecurringProcessor: "${entry.name}" already processed for ${dueDate.toIso8601String()}, skipping');
          entry.nextDueDate = entry.getNextOccurrence();
          if (entry.endDate != null && entry.nextDueDate.isAfter(entry.endDate!)) {
            entry.isActive = false;
            break;
          }
          continue;
        }

        // Create the transaction with the actual due time
        final tx = TransactionModel(
          id: txId,
          amount: entry.amount,
          type: entry.type,
          categoryId: entry.categoryId,
          accountId: entry.accountId,
          date: loopDue,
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

        created = true;
        debugPrint('RecurringProcessor: ✅ auto-added "${entry.name}" ($currency${entry.amount}) for ${loopDue.toIso8601String()}');

        // Advance to next occurrence
        entry.nextDueDate = entry.getNextOccurrence();
        if (entry.endDate != null && entry.nextDueDate.isAfter(entry.endDate!)) {
          entry.isActive = false;
          break;
        }
      }
      await entry.save();

      // Notify user only if we actually created something
      if (created) {
        await InAppNotificationManager.create(
          osNotificationId: 400 + entry.id.hashCode.abs() % 100,
          title: entry.type == TransactionType.income ? 'Income Added' : 'Expense Added',
          body: '${entry.name}: $currency${entry.amount.toStringAsFixed(0)} auto-added.',
          type: NotificationType.success,
        );
      }
    } catch (e) {
      debugPrint('RecurringProcessor auto error for ${entry.name}: $e');
    }
  }

  /// Smart mode: send OS + in-app notification for confirmation.
  /// Returns true if a notification was sent.
  Future<bool> _processSmart(RecurringTransactionModel entry) async {
    try {
      final settings = Hive.box('settings');
      final currency = settings.get('currency', defaultValue: '₹') as String;

      // Use normalized date key for dedup (date-only, no time drift)
      final normalizedMs = DateTime(
        entry.nextDueDate.year, entry.nextDueDate.month, entry.nextDueDate.day,
      ).millisecondsSinceEpoch;
      final notifiedKey = 'notified_${entry.id}_$normalizedMs';
      if (settings.get(notifiedKey, defaultValue: false) as bool) {
        debugPrint('RecurringProcessor: smart notification already sent for "${entry.name}", skipping');
        return false;
      }

      await InAppNotificationManager.create(
        osNotificationId: 400 + entry.id.hashCode.abs() % 100,
        title: entry.type == TransactionType.income
            ? '${entry.name} — Income Due'
            : '${entry.name} — Payment Due',
        body: '$currency${entry.amount.toStringAsFixed(0)} is due now. Open Recurring to confirm or skip.',
        type: NotificationType.actionRequired,
        actionType: 'open_recurring',
      );

      // Mark as notified so we don't spam
      await settings.put(notifiedKey, true);

      debugPrint('RecurringProcessor: ✅ smart notification sent for "${entry.name}"');
      return true;
    } catch (e) {
      debugPrint('RecurringProcessor smart error for ${entry.name}: $e');
      return false;
    }
  }
}

/// Provider for the recurring processor — tied to app lifecycle.
final recurringProcessorProvider = Provider<RecurringProcessor>((ref) {
  return RecurringProcessor(ref);
});
