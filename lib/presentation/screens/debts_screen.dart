import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/presentation/providers/providers.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    final debts = ref.watch(debtsProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final owedToMe = debts.where((d) => d.type == DebtType.owedToMe).toList();
    final owedByMe = debts.where((d) => d.type == DebtType.owedByMe).toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Debts & Loans', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.primary,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Owed to Me'),
            Tab(text: 'Owed by Me'),
          ],
        ),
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
              onTap: () => _showAddDebtSheet(context),
              borderRadius: BorderRadius.circular(20),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline_rounded, color: Colors.white),
                  SizedBox(width: 12),
                  Text(
                    'Add New Debt/Loan',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _DebtList(items: owedToMe, currency: currency, isDark: isDark),
          _DebtList(items: owedByMe, currency: currency, isDark: isDark),
        ],
      ),
    );
  }

  void _showAddDebtSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddDebtBottomSheet(),
    );
  }
}

class _DebtList extends ConsumerWidget {
  final List<DebtModel> items;
  final String currency;
  final bool isDark;

  const _DebtList({required this.items, required this.currency, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.handshake_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text('No records found', style: TextStyle(fontSize: 18, color: Colors.grey[400])),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final debt = items[i];
        final color = debt.type == DebtType.owedToMe ? Colors.green : Colors.red;
        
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  debt.isPaid ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                  color: debt.isPaid ? Colors.grey : color,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.personName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        decoration: debt.isPaid ? TextDecoration.lineThrough : null,
                        color: debt.isPaid ? Colors.grey : null,
                      ),
                    ),
                    Text(
                      DateFormat('MMM dd, yyyy').format(debt.date),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    if (debt.accountId != null) ...[
                      const SizedBox(height: 2),
                      Builder(builder: (context) {
                        final accounts = ref.watch(accountsProvider);
                        final acc = accounts.where((a) => a.id == debt.accountId).firstOrNull;
                        if (acc == null) return const SizedBox.shrink();
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              acc.type == AccountType.cash ? Icons.payments_rounded
                                  : acc.type == AccountType.bank ? Icons.account_balance_rounded
                                  : acc.type == AccountType.wallet ? Icons.wallet_rounded
                                  : Icons.credit_card_rounded,
                              size: 12, color: Colors.grey[400],
                            ),
                            const SizedBox(width: 4),
                            Text(acc.name, style: TextStyle(fontSize: 11, color: Colors.grey[400])),
                          ],
                        );
                      }),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(
                    amount: debt.amount,
                    currency: currency,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: debt.isPaid ? Colors.grey : color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          if (debt.isPaid) {
                            // Simply mark unpaid — no transaction reversal
                            ref.read(debtsProvider.notifier).togglePaid(debt);
                          } else {
                            // Show account picker before marking paid
                            _showSettleDialog(context, ref, debt, currency);
                          }
                        },
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                        child: Text(
                          debt.isPaid ? 'Mark Unpaid' : 'Mark Paid',
                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _showDeleteDialog(context, ref, debt, currency),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.grey),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSettleDialog(BuildContext context, WidgetRef ref, DebtModel debt, String currency) {
    final accounts = ref.read(accountsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // owedToMe = someone pays me back → income to my account
    // owedByMe = I pay someone back  → expense from my account
    final isReceiving = debt.type == DebtType.owedToMe;

    // Sort accounts so the linked account appears first
    final sortedAccounts = List.of(accounts);
    if (debt.accountId != null) {
      sortedAccounts.sort((a, b) {
        if (a.id == debt.accountId) return -1;
        if (b.id == debt.accountId) return 1;
        return 0;
      });
    }

    bool isPartial = false;
    final partialController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isReceiving ? 'Receive Payment' : 'Make Payment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Payment type toggle
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() { isPartial = false; partialController.clear(); }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !isPartial ? Colors.green.withValues(alpha: 0.15) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: !isPartial ? Colors.green : Colors.grey.withValues(alpha: 0.3)),
                          ),
                          alignment: Alignment.center,
                          child: Text('Full Payment', style: TextStyle(
                            fontWeight: !isPartial ? FontWeight.bold : FontWeight.normal,
                            color: !isPartial ? Colors.green : Colors.grey,
                            fontSize: 13,
                          )),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => isPartial = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isPartial ? Colors.orange.withValues(alpha: 0.15) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isPartial ? Colors.orange : Colors.grey.withValues(alpha: 0.3)),
                          ),
                          alignment: Alignment.center,
                          child: Text('Partial Payment', style: TextStyle(
                            fontWeight: isPartial ? FontWeight.bold : FontWeight.normal,
                            color: isPartial ? Colors.orange : Colors.grey,
                            fontSize: 13,
                          )),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Show total or partial amount
                if (!isPartial)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${isReceiving ? "Receiving" : "Paying"} full amount: $currency${NumberFormat('#,##0.00').format(debt.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Text('Remaining: $currency${NumberFormat('#,##0.00').format(debt.amount)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  const SizedBox(height: 8),
                  TextField(
                    controller: partialController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    maxLength: 12,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: 'Payment Amount',
                      labelStyle: TextStyle(color: Colors.grey[500]),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 14, top: 12),
                        child: Text(currency, style: TextStyle(color: Colors.grey[500], fontSize: 16)),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),
                Text(
                  isReceiving ? 'Select account to receive into:' : 'Select account to pay from:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                ),
                const SizedBox(height: 8),
                ...sortedAccounts.map((acc) {
                  final isLinked = acc.id == debt.accountId;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      acc.type == AccountType.cash ? Icons.payments_rounded
                          : acc.type == AccountType.bank ? Icons.account_balance_rounded
                          : acc.type == AccountType.wallet ? Icons.wallet_rounded
                          : Icons.credit_card_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Row(
                      children: [
                        Text(acc.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (isLinked) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                            child: Text('Original', style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                    onTap: () async {
                      // Determine payment amount
                      double payAmount;
                      if (isPartial) {
                        payAmount = double.tryParse(partialController.text.trim()) ?? 0;
                        if (payAmount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        if (payAmount > debt.amount) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Amount cannot exceed $currency${NumberFormat('#,##0.00').format(debt.amount)}'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                      } else {
                        payAmount = debt.amount;
                      }

                      Navigator.pop(ctx);

                      // Ensure "Liability" category exists for settlement type
                      final categories = ref.read(categoriesProvider);
                      final txType = isReceiving ? TransactionType.income : TransactionType.expense;
                      var liabilityCategory = categories.where((c) => c.name == 'Liability' && c.type == txType).firstOrNull;
                      if (liabilityCategory == null) {
                        liabilityCategory = CategoryModel(
                          id: 'default_liability_${txType.name}',
                          name: 'Liability',
                          type: txType,
                          iconCode: Icons.handshake_rounded.codePoint,
                          iconFamily: 'MaterialIcons',
                        );
                        await ref.read(categoriesProvider.notifier).addCategory(liabilityCategory);
                      }

                      // Create the settlement transaction
                      final transaction = TransactionModel(
                        id: const Uuid().v4(),
                        amount: payAmount,
                        type: txType,
                        categoryId: liabilityCategory.id,
                        accountId: acc.id,
                        date: DateTime.now(),
                        note: '${isReceiving ? "Received from" : "Paid to"} ${debt.personName}${isPartial ? " (partial)" : ""}',
                      );

                      await ref.read(transactionsProvider.notifier).addTransaction(transaction);

                      if (isPartial && payAmount < debt.amount) {
                        // Partial payment — reduce the remaining amount
                        debt.amount -= payAmount;
                        await ref.read(debtsProvider.notifier).updateDebt(debt);
                      } else {
                        // Full payment — mark as paid
                        await ref.read(debtsProvider.notifier).togglePaid(debt);
                      }

                      if (context.mounted) {
                        final remaining = isPartial && payAmount < debt.amount + payAmount
                            ? debt.amount
                            : 0.0;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              remaining > 0
                                  ? '${isReceiving ? "Received" : "Paid"} $currency${NumberFormat('#,##0.00').format(payAmount)} via ${acc.name} — $currency${NumberFormat('#,##0.00').format(remaining)} remaining'
                                  : '${isReceiving ? "Received" : "Paid"} $currency${NumberFormat('#,##0.00').format(payAmount)} via ${acc.name} — Fully settled!',
                            ),
                            backgroundColor: remaining > 0 ? Colors.orange : Colors.green,
                          ),
                        );
                      }
                    },
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, DebtModel debt, String currency) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLent = debt.type == DebtType.owedToMe;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            const SizedBox(width: 8),
            const Expanded(child: Text('Delete Record')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[300] : Colors.grey[700], height: 1.5),
                children: [
                  const TextSpan(text: 'Are you sure you want to delete '),
                  TextSpan(text: '$currency${debt.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextSpan(text: isLent ? ' lent to ' : ' borrowed from '),
                  TextSpan(text: debt.personName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const TextSpan(text: '?'),
                ],
              ),
            ),
            if (!debt.isPaid) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 16, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This debt is still unpaid. Deleting it will not reverse the ${isLent ? "deducted" : "added"} amount from your account.',
                        style: const TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(debtsProvider.notifier).deleteDebt(debt.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Deleted ${debt.personName}\'s debt record'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class AddDebtBottomSheet extends ConsumerStatefulWidget {
  const AddDebtBottomSheet({super.key});

  @override
  ConsumerState<AddDebtBottomSheet> createState() => _AddDebtBottomSheetState();
}

class _AddDebtBottomSheetState extends ConsumerState<AddDebtBottomSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  DebtType _type = DebtType.owedToMe;
  String? _accountId;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final amountText = _amountController.text.trim();
    if (name.isEmpty) {
      _showError('Please enter a person name');
      return;
    }
    if (amountText.isEmpty || (double.tryParse(amountText) ?? 0) <= 0) {
      _showError('Please enter a valid amount');
      return;
    }
    if (_accountId == null) {
      _showError('Please select an account');
      return;
    }

    final amount = double.tryParse(amountText) ?? 0;
    final currency = ref.read(currencyProvider);

    // Create the debt entry
    final debt = DebtModel(
      id: const Uuid().v4(),
      personName: name,
      amount: amount,
      type: _type,
      date: DateTime.now(),
      accountId: _accountId,
    );
    await ref.read(debtsProvider.notifier).addDebt(debt);

    // Create a transaction to reflect the money flow:
    // owedToMe (I lent money) → money LEAVES my account → expense
    // owedByMe (I borrowed)   → money ENTERS my account → income
    final isLending = _type == DebtType.owedToMe;

    // Ensure "Liability" category exists
    final categories = ref.read(categoriesProvider);
    final txType = isLending ? TransactionType.expense : TransactionType.income;
    var liabilityCategory = categories.where((c) => c.name == 'Liability' && c.type == txType).firstOrNull;
    if (liabilityCategory == null) {
      liabilityCategory = CategoryModel(
        id: 'default_liability_${txType.name}',
        name: 'Liability',
        type: txType,
        iconCode: Icons.handshake_rounded.codePoint,
        iconFamily: 'MaterialIcons',
      );
      await ref.read(categoriesProvider.notifier).addCategory(liabilityCategory);
    }

    final transaction = TransactionModel(
      id: const Uuid().v4(),
      amount: amount,
      type: txType,
      categoryId: liabilityCategory.id,
      accountId: _accountId!,
      date: DateTime.now(),
      note: '${isLending ? "Lent to" : "Borrowed from"} $name',
    );
    await ref.read(transactionsProvider.notifier).addTransaction(transaction);

    if (mounted) {
      final accounts = ref.read(accountsProvider);
      final accName = accounts.where((a) => a.id == _accountId).firstOrNull?.name ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isLending
              ? '$currency${amount.toStringAsFixed(0)} deducted from $accName (lent to $name)'
              : '$currency${amount.toStringAsFixed(0)} added to $accName (borrowed from $name)'),
          backgroundColor: isLending ? Colors.orange : Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;
    final accounts = ref.watch(accountsProvider);
    final currency = ref.watch(currencyProvider);

    // Auto-select first account
    if (_accountId == null && accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2135) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('New Debt/Loan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),

            // Type toggle
            const SizedBox(height: 16),
            Row(
              children: [
                _TypeTab(
                  label: 'I Lent',
                  isSelected: _type == DebtType.owedToMe,
                  onTap: () => setState(() => _type = DebtType.owedToMe),
                  color: Colors.green,
                ),
                const SizedBox(width: 12),
                _TypeTab(
                  label: 'I Borrowed',
                  isSelected: _type == DebtType.owedByMe,
                  onTap: () => setState(() => _type = DebtType.owedByMe),
                  color: Colors.red,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _type == DebtType.owedToMe
                    ? 'Money will be deducted from the selected account'
                    : 'Money will be added to the selected account',
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ),

            // Person name
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              maxLength: 40,
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Person Name',
                labelStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.person_rounded, color: Colors.grey[500]),
              ),
            ),

            // Amount
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(color: textColor),
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Amount',
                labelStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Padding(padding: const EdgeInsets.only(left: 16, top: 12), child: Text(currency, style: TextStyle(color: Colors.grey[500], fontSize: 16))),
              ),
            ),

            // Account selection
            const SizedBox(height: 16),
            Text(
              _type == DebtType.owedToMe ? 'Deduct from Account' : 'Add to Account',
              style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: accounts.map((acc) {
                  final selected = acc.id == _accountId;
                  IconData icon;
                  switch (acc.type) {
                    case AccountType.cash:
                      icon = Icons.payments_rounded;
                    case AccountType.bank:
                      icon = Icons.account_balance_rounded;
                    case AccountType.wallet:
                      icon = Icons.wallet_rounded;
                    case AccountType.creditCard:
                      icon = Icons.credit_card_rounded;
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(icon, size: 16, color: selected ? Colors.white : Colors.grey[600]),
                      label: Text(acc.name, style: TextStyle(color: selected ? Colors.white : textColor, fontSize: 13)),
                      selected: selected,
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: fieldColor,
                      onSelected: (_) => setState(() => _accountId = acc.id),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Save
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text('Save Record', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color color;

  const _TypeTab({required this.label, required this.isSelected, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        ),
      ),
    );
  }
}
