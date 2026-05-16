import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/repositories/account_repository.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/widgets/add_account_bottom_sheet.dart';

class ManageAccountsScreen extends ConsumerWidget {
  const ManageAccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Manage Accounts', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).padding.bottom + 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                isDark ? const Color(0xFF131521).withValues(alpha: 0) : Colors.white.withValues(alpha: 0),
                isDark ? const Color(0xFF131521) : Colors.white,
              ],
              stops: const [0.0, 0.4]),
        ),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: isDark ? [const Color(0xFF3D5AFE), const Color(0xFF304FFE)] : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? const Color(0xFF3D5AFE) : const Color(0xFF6366F1)).withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddAccountBottomSheet(),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline_rounded, color: Colors.white),
                  SizedBox(width: 12),
                  Text(
                    'Add New Account',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        itemCount: accounts.length,
        itemBuilder: (context, i) {
          final acc = accounts[i];
          IconData icon;
          Color color;
          
          switch (acc.type) {
            case AccountType.cash:
              icon = Icons.payments_rounded;
              color = Colors.green;
              break;
            case AccountType.bank:
              icon = Icons.account_balance_rounded;
              color = Colors.blue;
              break;
            case AccountType.wallet:
              icon = Icons.wallet_rounded;
              color = Colors.purple;
              break;
            case AccountType.creditCard:
              icon = Icons.credit_card_rounded;
              color = Colors.orange;
              break;
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2135) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(acc.type.toString().split('.').last.toUpperCase(), style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MoneyText(
                      amount: acc.balance,
                      currency: currency,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (AccountRepository.isDefaultAccount(acc.id))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('Default', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AddAccountBottomSheet(initialAccount: acc),
                            );
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        if (!AccountRepository.isDefaultAccount(acc.id)) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () => _handleDelete(context, ref, acc),
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _handleDelete(BuildContext context, WidgetRef ref, AccountModel acc) {
    final notifier = ref.read(accountsProvider.notifier);
    final txnCount = notifier.getLinkedTransactionCount(acc.id);
    final recCount = notifier.getLinkedRecurringCount(acc.id);
    final totalLinked = txnCount + recCount;

    if (totalLinked == 0) {
      _showSimpleDeleteDialog(context, ref, acc);
    } else {
      _showSafeDeleteDialog(context, ref, acc, txnCount, recCount);
    }
  }

  void _showSimpleDeleteDialog(BuildContext context, WidgetRef ref, AccountModel acc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Account'),
        content: Text('Are you sure you want to delete "${acc.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(accountsProvider.notifier).deleteAccount(acc.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSafeDeleteDialog(BuildContext context, WidgetRef ref, AccountModel acc, int txnCount, int recCount) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accounts = ref.read(accountsProvider);
    final otherAccounts = accounts.where((a) => a.id != acc.id).toList();
    String? selectedTargetId = otherAccounts.isNotEmpty ? otherAccounts.first.id : null;

    final parts = <String>[];
    if (txnCount > 0) parts.add('$txnCount transaction${txnCount > 1 ? "s" : ""}');
    if (recCount > 0) parts.add('$recCount recurring entr${recCount > 1 ? "ies" : "y"}');
    final summary = parts.join(', ');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(child: Text('Delete "${acc.name}"')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('This account has $summary.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700])),
                const SizedBox(height: 20),

                if (otherAccounts.isNotEmpty) ...[
                  Text('Move to another account:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButton<String>(
                      value: selectedTargetId,
                      isExpanded: true,
                      underline: const SizedBox(),
                      dropdownColor: isDark ? const Color(0xFF2A2E44) : Colors.white,
                      items: otherAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                      onChanged: (v) => setDialogState(() => selectedTargetId = v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedTargetId != null ? () {
                        Navigator.pop(ctx);
                        ref.read(accountsProvider.notifier).safeMoveAndDelete(acc.id, selectedTargetId!);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Moved $summary to new account'), backgroundColor: Colors.green),
                        );
                      } : null,
                      style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text('Move & Delete'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                ],

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showDialog(
                        context: context,
                        builder: (ctx2) => AlertDialog(
                          backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          title: const Row(
                            children: [
                              Icon(Icons.delete_forever_rounded, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Final Confirmation'),
                            ],
                          ),
                          content: Text('This will permanently delete "${acc.name}" and $summary. Balances will be reverted. This cannot be undone.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700])),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx2), child: const Text('Cancel')),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx2);
                                ref.read(accountsProvider.notifier).safeDeleteAll(acc.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('"${acc.name}" and all linked data deleted'), backgroundColor: Colors.red),
                                );
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              child: const Text('Delete Everything'),
                            ),
                          ],
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('Delete Account & All Data'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }
}
