import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/core/theme/app_theme.dart';

class TransactionListItem extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel? category;
  final String? accountName;
  final String? toAccountName;
  final String currency;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;

  const TransactionListItem({
    super.key,
    required this.transaction,
    this.category,
    this.accountName,
    this.toAccountName,
    this.currency = '₹',
    this.onDismiss,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == TransactionType.expense;
    final isIncome = transaction.type == TransactionType.income;
    final isTransfer = transaction.type == TransactionType.transfer;
    
    final color = isTransfer 
        ? AppTheme.transferColor 
        : (isExpense ? AppTheme.expenseColor : AppTheme.incomeColor);
    
    final icon = isTransfer 
        ? Icons.swap_horiz_rounded 
        : (isExpense ? Icons.remove_rounded : Icons.add_rounded);

    return Dismissible(
      key: Key(transaction.id),
      direction: onDismiss != null ? DismissDirection.endToStart : DismissDirection.none,
      confirmDismiss: (_) async {
        if (onDismiss == null) return false;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Delete Transaction'),
            content: const Text('Are you sure you want to delete this transaction? This will also revert the account balance.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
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
        if (confirmed == true) {
          onDismiss!.call();
        }
        return false; // Don't auto-remove — let the provider rebuild handle it
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  category != null ? IconData(category!.iconCode, fontFamily: category!.iconFamily) : icon,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTransfer 
                        ? (accountName != null && toAccountName != null 
                            ? '$accountName → $toAccountName' 
                            : 'Transfer')
                        : (category?.name ?? 'Unknown'),
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          DateFormat('MMM dd, hh:mm a').format(transaction.date),
                          style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                        ),
                        if (!isTransfer && accountName != null) ...[
                          Text(' • ', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                          Flexible(
                            child: Text(
                              accountName!,
                              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(
                    amount: transaction.amount,
                    currency: currency,
                    prefix: isExpense ? '-' : (isIncome ? '+' : ''),
                    maxChars: 14,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: color,
                    ),
                  ),
                  if (transaction.note != null && transaction.note!.isNotEmpty)
                    Text(
                      transaction.note!,
                      style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

