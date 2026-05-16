import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/budget_model.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/data/repositories/account_repository.dart';
import 'package:money_management/data/repositories/category_repository.dart';
import 'package:money_management/data/repositories/transaction_repository.dart';
import 'package:money_management/data/repositories/budget_repository.dart';
import 'package:money_management/data/repositories/workspace_repository.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/notification_model.dart';
import 'package:money_management/data/repositories/recurring_repository.dart';
import 'package:money_management/data/services/recurring_processor.dart';
import 'package:money_management/data/services/widget_service.dart';
import 'package:money_management/main.dart' show openWorkspaceBoxes, closeWorkspaceBoxes, getCurrentPrefix;

import 'package:google_sign_in/google_sign_in.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/data/repositories/debt_repository.dart';

// Google Sign In
final googleSignInProvider = Provider<GoogleSignIn>((ref) => GoogleSignIn.instance);

// User Model
class UserModel {
  final String name;
  final String email;
  final String? photoUrl;

  UserModel({required this.name, required this.email, this.photoUrl});
}

// Auth — persisted to Hive settings
final authProvider = StateProvider<bool>((ref) {
  return Hive.box('settings').get('isLoggedIn', defaultValue: false) as bool;
});
final userProvider = StateProvider<UserModel?>((ref) {
  final box = Hive.box('settings');
  final name = box.get('userName') as String?;
  final email = box.get('userEmail') as String?;
  final photoUrl = box.get('userPhotoUrl') as String?;
  if (name != null && email != null) {
    return UserModel(name: name, email: email, photoUrl: photoUrl);
  }
  return null;
});

// ── User Prefix (derived from email) ─────────────────────────────────────

/// Provides the current user's prefix for box naming.
/// All user-specific boxes use this prefix.
final userPrefixProvider = Provider<String>((ref) {
  // Watch auth state so this updates on login/logout
  ref.watch(authProvider);
  return getCurrentPrefix();
});

// ── Workspace System (per-user) ──────────────────────────────────────────

final workspaceBoxProvider = Provider<Box<WorkspaceModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  return Hive.box<WorkspaceModel>('ws_$prefix');
});

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  return WorkspaceRepository(ref.watch(workspaceBoxProvider));
});

// Active workspace ID (persisted per user in settings box)
final activeWorkspaceProvider = StateNotifierProvider<ActiveWorkspaceNotifier, String>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  return ActiveWorkspaceNotifier(prefix);
});

class ActiveWorkspaceNotifier extends StateNotifier<String> {
  final String _prefix;

  ActiveWorkspaceNotifier(this._prefix)
      : super(Hive.box('settings').get('activeWorkspaceId_$_prefix', defaultValue: 'personal') as String);

  Future<void> switchWorkspace(String newId) async {
    if (newId == state) return;
    final oldId = state;
    await openWorkspaceBoxes(_prefix, newId);
    state = newId;
    Hive.box('settings').put('activeWorkspaceId_$_prefix', newId);
    await closeWorkspaceBoxes(_prefix, oldId);
  }
}

// List of all workspaces
final workspaceListProvider = StateNotifierProvider<WorkspaceListNotifier, List<WorkspaceModel>>((ref) {
  ref.watch(userPrefixProvider);
  return WorkspaceListNotifier(ref);
});

class WorkspaceListNotifier extends StateNotifier<List<WorkspaceModel>> {
  final Ref ref;
  WorkspaceListNotifier(this.ref) : super([]) {
    loadWorkspaces();
  }

  void loadWorkspaces() {
    state = ref.read(workspaceRepositoryProvider).getWorkspaces();
  }

  Future<void> addWorkspace(WorkspaceModel workspace) async {
    await ref.read(workspaceRepositoryProvider).addWorkspace(workspace);
    loadWorkspaces();
  }

  Future<void> renameWorkspace(String id, String newName) async {
    await ref.read(workspaceRepositoryProvider).renameWorkspace(id, newName);
    loadWorkspaces();
  }

  Future<void> deleteWorkspace(String id) async {
    await ref.read(workspaceRepositoryProvider).deleteWorkspace(id);
    loadWorkspaces();
  }
}

// Current workspace name (derived)
final activeWorkspaceNameProvider = Provider<String>((ref) {
  final id = ref.watch(activeWorkspaceProvider);
  final workspaces = ref.watch(workspaceListProvider);
  final match = workspaces.where((w) => w.id == id);
  return match.isNotEmpty ? match.first.name : 'Personal';
});

// ── Data Boxes (per-user + per-workspace) ─────────────────────────────────

final categoryBoxProvider = Provider<Box<CategoryModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<CategoryModel>('cat_${prefix}_$workspaceId');
});

final accountBoxProvider = Provider<Box<AccountModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<AccountModel>('acc_${prefix}_$workspaceId');
});

final transactionBoxProvider = Provider<Box<TransactionModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<TransactionModel>('txn_${prefix}_$workspaceId');
});

final budgetBoxProvider = Provider<Box<BudgetModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<BudgetModel>('bgt_${prefix}_$workspaceId');
});

final debtBoxProvider = Provider<Box<DebtModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<DebtModel>('dbt_${prefix}_$workspaceId');
});

// ── Repositories ──────────────────────────────────────────────────────────

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(categoryBoxProvider));
});

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(accountBoxProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(transactionBoxProvider));
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(ref.watch(budgetBoxProvider));
});

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  return DebtRepository(ref.watch(debtBoxProvider));
});

// ── State Notifiers ───────────────────────────────────────────────────────

final debtsProvider = StateNotifierProvider<DebtNotifier, List<DebtModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return DebtNotifier(ref);
});

class DebtNotifier extends StateNotifier<List<DebtModel>> {
  final Ref ref;
  DebtNotifier(this.ref) : super([]) {
    loadDebts();
  }

  void loadDebts() {
    state = ref.read(debtRepositoryProvider).getDebts();
  }

  Future<void> addDebt(DebtModel debt) async {
    await ref.read(debtRepositoryProvider).addDebt(debt);
    loadDebts();
  }

  Future<void> deleteDebt(String id) async {
    await ref.read(debtRepositoryProvider).deleteDebt(id);
    loadDebts();
  }

  Future<void> updateDebt(DebtModel debt) async {
    await ref.read(debtRepositoryProvider).updateDebt(debt);
    loadDebts();
  }

  Future<void> togglePaid(DebtModel debt) async {
    debt.isPaid = !debt.isPaid;
    await ref.read(debtRepositoryProvider).updateDebt(debt);
    loadDebts();
  }
}

final transactionsProvider = StateNotifierProvider<TransactionNotifier, List<TransactionModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return TransactionNotifier(ref);
});

class TransactionNotifier extends StateNotifier<List<TransactionModel>> {
  final Ref ref;
  TransactionNotifier(this.ref) : super([]) {
    loadTransactions();
  }

  void loadTransactions() {
    state = ref.read(transactionRepositoryProvider).getTransactions();
    WidgetService.updateWidgets();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await ref.read(transactionRepositoryProvider).addTransaction(transaction);

    double amount = transaction.amount;
    if (transaction.type == TransactionType.expense) {
      await ref.read(accountRepositoryProvider).updateBalance(transaction.accountId, -amount);
    } else if (transaction.type == TransactionType.income) {
      await ref.read(accountRepositoryProvider).updateBalance(transaction.accountId, amount);
    } else if (transaction.type == TransactionType.transfer && transaction.toAccountId != null) {
      await ref.read(accountRepositoryProvider).updateBalance(transaction.accountId, -amount);
      await ref.read(accountRepositoryProvider).updateBalance(transaction.toAccountId!, amount);
    }

    loadTransactions();
    ref.read(accountsProvider.notifier).loadAccounts();
    WidgetService.updateWidgets();
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    await ref.read(transactionRepositoryProvider).deleteTransaction(transaction.id);

    // Revert account balance (inverse of original transaction effect)
    final accRepo = ref.read(accountRepositoryProvider);
    double amount = transaction.amount;
    if (transaction.type == TransactionType.expense) {
      await accRepo.updateBalance(transaction.accountId, amount);
    } else if (transaction.type == TransactionType.income) {
      await accRepo.updateBalance(transaction.accountId, -amount);
    } else if (transaction.type == TransactionType.transfer) {
      await accRepo.updateBalance(transaction.accountId, amount);
      if (transaction.toAccountId != null) {
        await accRepo.updateBalance(transaction.toAccountId!, -amount);
      }
    }

    // Force reload both providers to ensure UI reflects the changes
    loadTransactions();
    ref.read(accountsProvider.notifier).loadAccounts();
    WidgetService.updateWidgets();
  }

  Future<void> updateTransaction(TransactionModel oldTx, TransactionModel newTx) async {
    double oldAmount = oldTx.amount;
    if (oldTx.type == TransactionType.expense) {
      await ref.read(accountRepositoryProvider).updateBalance(oldTx.accountId, oldAmount);
    } else if (oldTx.type == TransactionType.income) {
      await ref.read(accountRepositoryProvider).updateBalance(oldTx.accountId, -oldAmount);
    } else if (oldTx.type == TransactionType.transfer) {
      await ref.read(accountRepositoryProvider).updateBalance(oldTx.accountId, oldAmount);
      if (oldTx.toAccountId != null) {
        await ref.read(accountRepositoryProvider).updateBalance(oldTx.toAccountId!, -oldAmount);
      }
    }

    double newAmount = newTx.amount;
    if (newTx.type == TransactionType.expense) {
      await ref.read(accountRepositoryProvider).updateBalance(newTx.accountId, -newAmount);
    } else if (newTx.type == TransactionType.income) {
      await ref.read(accountRepositoryProvider).updateBalance(newTx.accountId, newAmount);
    } else if (newTx.type == TransactionType.transfer && newTx.toAccountId != null) {
      await ref.read(accountRepositoryProvider).updateBalance(newTx.accountId, -newAmount);
      await ref.read(accountRepositoryProvider).updateBalance(newTx.toAccountId!, newAmount);
    }

    await ref.read(transactionRepositoryProvider).updateTransaction(newTx);
    loadTransactions();
    ref.read(accountsProvider.notifier).loadAccounts();
    WidgetService.updateWidgets();
  }
}

final accountsProvider = StateNotifierProvider<AccountNotifier, List<AccountModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return AccountNotifier(ref);
});

class AccountNotifier extends StateNotifier<List<AccountModel>> {
  final Ref ref;
  AccountNotifier(this.ref) : super([]) {
    loadAccounts();
  }

  void loadAccounts() {
    state = ref.read(accountRepositoryProvider).getAccounts();
  }

  Future<void> addAccount(AccountModel account) async {
    await ref.read(accountRepositoryProvider).addAccount(account);
    loadAccounts();
  }

  Future<void> deleteAccount(String id) async {
    if (AccountRepository.isDefaultAccount(id)) return;
    await ref.read(accountRepositoryProvider).deleteAccount(id);
    loadAccounts();
  }

  Future<void> updateAccount(AccountModel account) async {
    await ref.read(accountRepositoryProvider).updateAccount(account);
    loadAccounts();
  }

  /// Count transactions linked to an account (as source or destination).
  int getLinkedTransactionCount(String accountId) {
    return ref.read(transactionsProvider).where((t) => t.accountId == accountId || t.toAccountId == accountId).length;
  }

  /// Count recurring entries linked to an account.
  int getLinkedRecurringCount(String accountId) {
    return ref.read(recurringProvider).where((r) => r.accountId == accountId).length;
  }

  /// Move all linked transactions to another account, then delete.
  Future<void> safeMoveAndDelete(String fromId, String toId) async {
    final txnBox = ref.read(transactionBoxProvider);
    for (final t in txnBox.values.toList()) {
      if (t.accountId == fromId || t.toAccountId == fromId) {
        final updated = TransactionModel(
          id: t.id, amount: t.amount, type: t.type,
          categoryId: t.categoryId,
          accountId: t.accountId == fromId ? toId : t.accountId,
          toAccountId: t.toAccountId == fromId ? toId : t.toAccountId,
          date: t.date, note: t.note,
        );
        await txnBox.put(t.id, updated);
      }
    }

    // Move recurring entries
    final recBox = ref.read(recurringBoxProvider);
    for (final r in recBox.values.where((r) => r.accountId == fromId).toList()) {
      r.accountId = toId;
      await r.save();
    }

    await ref.read(accountRepositoryProvider).deleteAccount(fromId);
    loadAccounts();
    ref.read(transactionsProvider.notifier).loadTransactions();
    ref.read(recurringProvider.notifier).load();
    await recalculateBalances();
  }

  /// Delete account and ALL linked data.
  Future<void> safeDeleteAll(String accountId) async {
    // Delete transactions and revert balances
    final transactions = ref.read(transactionsProvider).where((t) => t.accountId == accountId || t.toAccountId == accountId).toList();
    for (final t in transactions) {
      await ref.read(transactionsProvider.notifier).deleteTransaction(t);
    }

    // Delete recurring entries
    final recBox = ref.read(recurringBoxProvider);
    for (final r in recBox.values.where((r) => r.accountId == accountId).toList()) {
      await recBox.delete(r.id);
    }

    await ref.read(accountRepositoryProvider).deleteAccount(accountId);
    loadAccounts();
    ref.read(transactionsProvider.notifier).loadTransactions();
    ref.read(recurringProvider.notifier).load();
  }

  /// Recalculate all account balances from transactions.
  Future<void> recalculateBalances() async {
    final accounts = ref.read(accountRepositoryProvider).getAccounts();
    final transactions = ref.read(transactionRepositoryProvider).getTransactions();

    for (final acc in accounts) {
      acc.balance = 0;
      await acc.save();
    }

    for (final t in transactions) {
      if (t.type == TransactionType.expense) {
        await ref.read(accountRepositoryProvider).updateBalance(t.accountId, -t.amount);
      } else if (t.type == TransactionType.income) {
        await ref.read(accountRepositoryProvider).updateBalance(t.accountId, t.amount);
      } else if (t.type == TransactionType.transfer) {
        await ref.read(accountRepositoryProvider).updateBalance(t.accountId, -t.amount);
        if (t.toAccountId != null) {
          await ref.read(accountRepositoryProvider).updateBalance(t.toAccountId!, t.amount);
        }
      }
    }

    loadAccounts();
  }
}

final categoriesProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return CategoryNotifier(ref);
});

class CategoryNotifier extends StateNotifier<List<CategoryModel>> {
  final Ref ref;
  CategoryNotifier(this.ref) : super([]) {
    loadCategories();
  }

  void loadCategories() {
    state = ref.read(categoryRepositoryProvider).getCategories();
  }

  Future<void> addCategory(CategoryModel category) async {
    await ref.read(categoryRepositoryProvider).addCategory(category);
    loadCategories();
  }

  Future<void> deleteCategory(String id) async {
    await ref.read(categoryRepositoryProvider).deleteCategory(id);
    loadCategories();
  }

  /// Count transactions linked to a category.
  int getLinkedTransactionCount(String categoryId) {
    return ref.read(transactionsProvider).where((t) => t.categoryId == categoryId).length;
  }

  /// Count budgets linked to a category.
  int getLinkedBudgetCount(String categoryId) {
    return ref.read(budgetsProvider).where((b) => b.categoryId == categoryId).length;
  }

  /// Count recurring entries linked to a category.
  int getLinkedRecurringCount(String categoryId) {
    return ref.read(recurringProvider).where((r) => r.categoryId == categoryId).length;
  }

  /// Move all linked data to another category, then delete.
  Future<void> safeMoveAndDelete(String fromId, String toId) async {
    // Move transactions
    final txnBox = ref.read(transactionBoxProvider);
    for (final t in txnBox.values.where((t) => t.categoryId == fromId).toList()) {
      final updated = TransactionModel(
        id: t.id, amount: t.amount, type: t.type,
        categoryId: toId, accountId: t.accountId,
        toAccountId: t.toAccountId, date: t.date, note: t.note,
      );
      await txnBox.put(t.id, updated);
    }

    // Move budgets
    final bgtBox = ref.read(budgetBoxProvider);
    for (final b in bgtBox.values.where((b) => b.categoryId == fromId).toList()) {
      final updated = BudgetModel(
        id: b.id, categoryId: toId,
        limitAmount: b.limitAmount, month: b.month,
      );
      await bgtBox.put(b.id, updated);
    }

    // Move recurring entries
    final recBox = ref.read(recurringBoxProvider);
    for (final r in recBox.values.where((r) => r.categoryId == fromId).toList()) {
      r.categoryId = toId;
      await r.save();
    }

    // Delete the category
    await ref.read(categoryRepositoryProvider).deleteCategory(fromId);

    // Reload all affected providers
    loadCategories();
    ref.read(transactionsProvider.notifier).loadTransactions();
    ref.read(budgetsProvider.notifier).loadBudgets();
    ref.read(recurringProvider.notifier).load();
  }

  /// Delete category and ALL linked data (cascade delete).
  Future<void> safeDeleteAll(String categoryId) async {
    // Delete transactions and revert balances
    final transactions = ref.read(transactionsProvider).where((t) => t.categoryId == categoryId).toList();
    for (final t in transactions) {
      await ref.read(transactionsProvider.notifier).deleteTransaction(t);
    }

    // Delete budgets
    final bgtBox = ref.read(budgetBoxProvider);
    for (final b in bgtBox.values.where((b) => b.categoryId == categoryId).toList()) {
      await bgtBox.delete(b.id);
    }

    // Delete recurring entries
    final recBox = ref.read(recurringBoxProvider);
    for (final r in recBox.values.where((r) => r.categoryId == categoryId).toList()) {
      await recBox.delete(r.id);
    }

    // Delete the category
    await ref.read(categoryRepositoryProvider).deleteCategory(categoryId);

    // Reload all affected providers
    loadCategories();
    ref.read(transactionsProvider.notifier).loadTransactions();
    ref.read(accountsProvider.notifier).loadAccounts();
    ref.read(budgetsProvider.notifier).loadBudgets();
    ref.read(recurringProvider.notifier).load();
  }
}

final budgetsProvider = StateNotifierProvider<BudgetNotifier, List<BudgetModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return BudgetNotifier(ref);
});

class BudgetNotifier extends StateNotifier<List<BudgetModel>> {
  final Ref ref;
  BudgetNotifier(this.ref) : super([]) {
    loadBudgets();
  }

  void loadBudgets() {
    state = ref.read(budgetRepositoryProvider).getBudgets();
  }

  Future<void> addBudget(BudgetModel budget) async {
    await ref.read(budgetRepositoryProvider).addBudget(budget);
    loadBudgets();
  }

  Future<void> deleteBudget(String id) async {
    await ref.read(budgetRepositoryProvider).deleteBudget(id);
    loadBudgets();
  }
}

// ── Recurring Transactions ────────────────────────────────────────────────

final recurringBoxProvider = Provider<Box<RecurringTransactionModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<RecurringTransactionModel>('rec_${prefix}_$workspaceId');
});

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepository(ref.watch(recurringBoxProvider));
});

final recurringProvider = StateNotifierProvider<RecurringNotifier, List<RecurringTransactionModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return RecurringNotifier(ref);
});

class RecurringNotifier extends StateNotifier<List<RecurringTransactionModel>> {
  final Ref ref;
  RecurringNotifier(this.ref) : super([]) {
    load();
  }

  void load() {
    state = ref.read(recurringRepositoryProvider).getAll();
  }

  /// Trigger the foreground processor to re-check immediately.
  void _triggerProcessor() {
    try {
      ref.read(recurringProcessorProvider).triggerNow();
    } catch (_) {
      // Processor might not be started yet — that's fine
    }
  }

  Future<void> add(RecurringTransactionModel entry) async {
    await ref.read(recurringRepositoryProvider).add(entry);
    load();
    _triggerProcessor();
  }

  Future<void> update(RecurringTransactionModel entry) async {
    await ref.read(recurringRepositoryProvider).update(entry);
    load();
    _triggerProcessor();
  }

  Future<void> delete(String id) async {
    await ref.read(recurringRepositoryProvider).delete(id);
    load();
  }

  Future<void> toggleActive(RecurringTransactionModel entry) async {
    entry.isActive = !entry.isActive;
    await entry.save();
    load();
    _triggerProcessor();
  }

  Future<void> advanceNextDueDate(String id) async {
    await ref.read(recurringRepositoryProvider).advanceNextDueDate(id);
    load();
  }
}

// Upcoming recurring entries (next 5, due soonest first)
final upcomingRecurringProvider = Provider<List<RecurringTransactionModel>>((ref) {
  final all = ref.watch(recurringProvider);
  final active = all.where((r) => r.isActive).toList()
    ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  return active.take(5).toList();
});

// ── In-App Notifications ──────────────────────────────────────────────────

final notificationBoxProvider = Provider<Box<InAppNotificationModel>>((ref) {
  final prefix = ref.watch(userPrefixProvider);
  final workspaceId = ref.watch(activeWorkspaceProvider);
  return Hive.box<InAppNotificationModel>('ntf_${prefix}_$workspaceId');
});

final notificationsProvider = StateNotifierProvider<NotificationNotifier, List<InAppNotificationModel>>((ref) {
  ref.watch(activeWorkspaceProvider);
  ref.watch(userPrefixProvider);
  return NotificationNotifier(ref);
});

class NotificationNotifier extends StateNotifier<List<InAppNotificationModel>> {
  final Ref ref;
  NotificationNotifier(this.ref) : super([]) {
    load();
  }

  void load() {
    try {
      final box = ref.read(notificationBoxProvider);
      final list = box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = list;
    } catch (_) {
      state = [];
    }
  }

  Future<void> markRead(String id) async {
    final box = ref.read(notificationBoxProvider);
    final n = box.get(id);
    if (n != null && !n.isRead) {
      n.isRead = true;
      await n.save();
      load();
    }
  }

  Future<void> markAllRead() async {
    final box = ref.read(notificationBoxProvider);
    for (final n in box.values) {
      if (!n.isRead) {
        n.isRead = true;
        await n.save();
      }
    }
    load();
  }

  Future<void> delete(String id) async {
    await ref.read(notificationBoxProvider).delete(id);
    load();
  }
}

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider);
  return notifications.where((n) => !n.isRead).length;
});

// Category-wise expense calculation for reports
final categorySpendingProvider = Provider.family<double, String>((ref, categoryId) {
  final transactions = ref.watch(transactionsProvider);
  return transactions
      .where((t) => t.categoryId == categoryId && t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);
});
