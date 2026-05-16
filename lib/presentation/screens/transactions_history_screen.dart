import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/screens/add_transaction_screen.dart';
import 'package:money_management/presentation/widgets/transaction_list_item.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';

class TransactionsHistoryScreen extends ConsumerWidget {
  const TransactionsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Sort by date descending
    final sortedTransactions = [...transactions]..sort((a, b) => b.date.compareTo(a.date));

    // Grouping by date
    final grouped = <String, List>{};
    for (var tx in sortedTransactions) {
      final dateKey = DateFormat('EEEE, MMM dd').format(tx.date);
      if (!grouped.containsKey(dateKey)) grouped[dateKey] = [];
      grouped[dateKey]!.add(tx);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Transaction History', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: sortedTransactions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_rounded, size: 64, color: isDark ? Colors.white10 : Colors.grey[200]),
                  const SizedBox(height: 16),
                  Text('No transactions found', style: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400])),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              itemCount: grouped.length,
              itemBuilder: (context, index) {
                final dateKey = grouped.keys.elementAt(index);
                final dayTxs = grouped[dateKey]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                      child: Text(
                        dateKey,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.grey[500] : Colors.grey[600],
                        ),
                      ),
                    ),
                    ...dayTxs.map((tx) {
                      final categoryList = categories.where((c) => c.id == tx.categoryId).toList();
                      final category = categoryList.isNotEmpty ? categoryList.first : null;
                      
                      final accounts = ref.watch(accountsProvider);
                      final acc = accounts.where((a) => a.id == tx.accountId).firstOrNull;
                      final toAcc = accounts.where((a) => a.id == tx.toAccountId).firstOrNull;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TransactionListItem(
                          transaction: tx,
                          category: category,
                          accountName: acc?.name,
                          toAccountName: toAcc?.name,
                          currency: currency,
                          onDismiss: () => ref.read(transactionsProvider.notifier).deleteTransaction(tx),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AddTransactionBottomSheet(
                                initialType: tx.type,
                                initialTransaction: tx,
                              ),
                            );
                          },
                        ),
                      );
                    }),
                    if (index == grouped.length - 1) const SizedBox(height: 160), 
                  ],
                );
              },
            ),
    );
  }
}
