import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/widgets/add_recurring_bottom_sheet.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:uuid/uuid.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the SAME provider the home screen uses — this is proven to work
    final allItems = ref.watch(recurringProvider);
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(categoriesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final items = List<RecurringTransactionModel>.from(allItems)
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

    final incomeItems = items.where((r) => r.type == TransactionType.income).toList();
    final expenseItems = items.where((r) => r.type == TransactionType.expense).toList();

    final activeIncome = incomeItems.where((r) => r.isActive).fold(0.0, (sum, r) => sum + r.amount);
    final activeExpense = expenseItems.where((r) => r.isActive).fold(0.0, (sum, r) => sum + r.amount);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Recurring', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const AddRecurringBottomSheet(),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 8,
            shadowColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 26),
              SizedBox(width: 10),
              Text('Add Recurring', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.autorenew_rounded, size: 60, color: Colors.orange[400]),
                  ),
                  const SizedBox(height: 24),
                  Text('No recurring transactions', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Add salary, subscriptions, or bills', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
              children: [
                _buildSummaryCard(context, currency, activeIncome, activeExpense, isDark),
                const SizedBox(height: 20),
                if (incomeItems.isNotEmpty) ...[
                  _sectionHeader('Recurring Income', Colors.green, incomeItems.length),
                  const SizedBox(height: 10),
                  ...incomeItems.map((r) => _buildCard(context, ref, r, currency, categories, isDark)),
                  const SizedBox(height: 20),
                ],
                if (expenseItems.isNotEmpty) ...[
                  _sectionHeader('Recurring Expenses', Colors.red, expenseItems.length),
                  const SizedBox(height: 10),
                  ...expenseItems.map((r) => _buildCard(context, ref, r, currency, categories, isDark)),
                ],
              ],
            ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, String currency, double income, double expense, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF3D5AFE), const Color(0xFF304FFE)]
              : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFF3D5AFE).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly Recurring', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.arrow_downward_rounded, color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 4),
                    Text('Income', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                  ]),
                  const SizedBox(height: 4),
                  MoneyText(amount: income, currency: currency, maxChars: 14, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
              ),
              Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.2)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.arrow_upward_rounded, color: Colors.redAccent, size: 16),
                      const SizedBox(width: 4),
                      Text('Expense', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                    ]),
                    const SizedBox(height: 4),
                    MoneyText(amount: expense, currency: currency, maxChars: 14, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, Color color, int count) {
    return Row(children: [
      Container(width: 4, height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: Text('$count', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
      ),
    ]);
  }

  Widget _buildCard(BuildContext context, WidgetRef ref, RecurringTransactionModel r, String currency, List<CategoryModel> categories, bool isDark) {
    final category = categories.where((c) => c.id == r.categoryId).firstOrNull;
    final daysUntil = r.nextDueDate.difference(DateTime.now()).inDays;
    final isOverdue = daysUntil < 0;
    final isDueToday = daysUntil == 0;
    final color = r.type == TransactionType.income ? Colors.green : Colors.red;

    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => AddRecurringBottomSheet(initial: r),
        );
      },
      child: Container(
        key: ValueKey(r.id),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2135) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isOverdue && r.isActive
              ? Border.all(color: Colors.red.withValues(alpha: 0.4), width: 1.5)
              : (!r.isActive ? Border.all(color: Colors.grey.withValues(alpha: 0.2)) : null),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.04), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Row 1: Icon + Name/tags + Amount/toggle
            Row(
              children: [
                // Category icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (r.isActive ? color : Colors.grey).withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    category != null ? IconData(category.iconCode, fontFamily: category.iconFamily) : Icons.autorenew_rounded,
                    color: r.isActive ? color : Colors.grey, size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                // Name + tags
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: r.isActive ? (isDark ? Colors.white : Colors.black87) : Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              r.frequencyLabel,
                              style: TextStyle(fontSize: 10, color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (r.mode == RecurrenceMode.auto ? Colors.blue : Colors.purple).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              r.mode == RecurrenceMode.auto ? 'Auto' : 'Smart',
                              style: TextStyle(fontSize: 10, color: r.mode == RecurrenceMode.auto ? Colors.blue : Colors.purple, fontWeight: FontWeight.w500),
                            ),
                          ),
                          if (isOverdue && r.isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Overdue',
                                style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ] else if (isDueToday && r.isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Due today',
                                style: TextStyle(fontSize: 10, color: Colors.orange, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Amount
                MoneyText(
                  amount: r.amount,
                  currency: currency,
                  maxChars: 12,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: r.isActive ? color : Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Divider
            Divider(height: 1, color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06)),
            const SizedBox(height: 10),
            // Row 2: Next date + actions
            Row(
              children: [
                Icon(Icons.calendar_today_rounded, size: 13, color: Colors.grey[500]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Next: ${DateFormat('MMM dd, yyyy').format(r.nextDueDate)}${r.dueTimeLabel != null ? ' at ${r.dueTimeLabel}' : ''}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                ),
                if (r.isActive && r.mode == RecurrenceMode.smart && !r.nextDueDate.isAfter(DateTime.now())) ...[
                  _actionButton(context, ref, r, currency, 'Confirm', Colors.green, Icons.check_rounded),
                  const SizedBox(width: 6),
                  _skipButton(context, ref, r),
                  const SizedBox(width: 8),
                ],
                // Toggle switch
                SizedBox(
                  height: 24,
                  width: 40,
                  child: Transform.scale(
                    scale: 0.7,
                    child: Switch.adaptive(
                      value: r.isActive,
                      onChanged: (_) => ref.read(recurringProvider.notifier).toggleActive(r),
                      activeTrackColor: color.withValues(alpha: 0.4),
                      activeThumbColor: color,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Delete button
                GestureDetector(
                  onTap: () => _showDeleteDialog(context, ref, r),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline_rounded, size: 18, color: Colors.grey[400]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, RecurringTransactionModel r) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Recurring'),
        content: Text('Delete "${r.name}"? Future auto-transactions will stop.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); ref.read(recurringProvider.notifier).delete(r.id); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(BuildContext context, WidgetRef ref, RecurringTransactionModel r, String currency, String label, Color color, IconData icon) {
    return SizedBox(
      height: 28,
      child: ElevatedButton.icon(
        onPressed: () async {
          final tx = TransactionModel(id: const Uuid().v4(), amount: r.amount, type: r.type, categoryId: r.categoryId, accountId: r.accountId, date: DateTime.now(), note: r.note ?? r.name);
          await ref.read(transactionsProvider.notifier).addTransaction(tx);
          await ref.read(recurringProvider.notifier).advanceNextDueDate(r.id);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${r.name}: $currency${r.amount.toStringAsFixed(0)} added'), backgroundColor: Colors.green));
          }
        },
        icon: Icon(icon, size: 14), label: Text(label, style: const TextStyle(fontSize: 11)),
        style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      ),
    );
  }

  Widget _skipButton(BuildContext context, WidgetRef ref, RecurringTransactionModel r) {
    return SizedBox(
      height: 28,
      child: OutlinedButton(
        onPressed: () async {
          await ref.read(recurringProvider.notifier).advanceNextDueDate(r.id);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${r.name} skipped')));
        },
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        child: const Text('Skip', style: TextStyle(fontSize: 11)),
      ),
    );
  }
}
