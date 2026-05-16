import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/widgets/transaction_list_item.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Group transactions by date
    final Map<String, List<dynamic>> grouped = {};
    for (var t in transactions) {
      final dateKey = DateFormat('MMMM dd, yyyy').format(t.date);
      if (grouped[dateKey] == null) grouped[dateKey] = [];
      grouped[dateKey]!.add(t);
    }

    final dateKeys = grouped.keys.toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Transactions', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.filter_list_rounded),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: transactions.isEmpty 
        ? _buildEmptyState(context, isDark)
        : ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: dateKeys.length,
            itemBuilder: (ctx, i) {
              final dateKey = dateKeys[i];
              final dateItems = grouped[dateKey]!;
              final isToday = dateKey == DateFormat('MMMM dd, yyyy').format(DateTime.now());

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 20, 0, 12),
                    child: Text(
                      isToday ? 'Today' : dateKey,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFF6B6B8A) : Colors.grey[600],
                      ),
                    ),
                  ),
                  ...dateItems.map((t) {
                    final cat = categories.isEmpty 
                        ? null 
                        : categories.firstWhere((c) => c.id == t.categoryId, orElse: () => categories.first);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TransactionListItem(
                        transaction: t,
                        category: cat,
                        currency: currency,
                        onDismiss: () {
                           HapticFeedback.lightImpact();
                           ref.read(transactionsProvider.notifier).deleteTransaction(t);
                        },
                      ),
                    );
                  }),
                ],
              );
            },
          ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text('No transactions yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[600])),
          const SizedBox(height: 8),
          Text('Your spending story begins here', style: TextStyle(color: Colors.grey[400])),
        ],
      ),
    );
  }
}

