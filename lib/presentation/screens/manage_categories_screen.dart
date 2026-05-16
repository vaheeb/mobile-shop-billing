import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/widgets/add_category_bottom_sheet.dart';

class ManageCategoriesScreen extends ConsumerWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final expenseCategories = categories.where((c) => c.type == TransactionType.expense).toList();
    final incomeCategories = categories.where((c) => c.type == TransactionType.income).toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Manage Categories', style: TextStyle(fontWeight: FontWeight.bold)),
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
              builder: (context) => const AddCategoryBottomSheet(),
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
              Text('Add New Category', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
      body: categories.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.category_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No categories yet', style: TextStyle(color: Colors.grey[500], fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  Text('Add some to start tracking!', style: TextStyle(color: Colors.grey[400])),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
              children: [
                if (expenseCategories.isNotEmpty) ...[
                  _sectionHeader('Expense Categories', Colors.red),
                  const SizedBox(height: 8),
                  ...expenseCategories.map((cat) => _buildCategoryCard(context, ref, cat, isDark)),
                  const SizedBox(height: 20),
                ],
                if (incomeCategories.isNotEmpty) ...[
                  _sectionHeader('Income Categories', Colors.green),
                  const SizedBox(height: 8),
                  ...incomeCategories.map((cat) => _buildCategoryCard(context, ref, cat, isDark)),
                ],
              ],
            ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Row(
      children: [
        Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, WidgetRef ref, CategoryModel cat, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2135) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(IconData(cat.iconCode, fontFamily: cat.iconFamily), color: Theme.of(context).colorScheme.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                if (cat.isDefault)
                  Text('Default', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary)),
              ],
            ),
          ),
          // Edit button
          IconButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => AddCategoryBottomSheet(initialCategory: cat),
              );
            },
            icon: const Icon(Icons.edit_rounded, size: 18, color: Colors.blue),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 4),
          // Delete button
          IconButton(
            onPressed: () => _handleDelete(context, ref, cat),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  void _handleDelete(BuildContext context, WidgetRef ref, CategoryModel cat) {
    final notifier = ref.read(categoriesProvider.notifier);
    final txnCount = notifier.getLinkedTransactionCount(cat.id);
    final bgtCount = notifier.getLinkedBudgetCount(cat.id);
    final recCount = notifier.getLinkedRecurringCount(cat.id);
    final totalLinked = txnCount + bgtCount + recCount;

    if (totalLinked == 0) {
      // No linked data — simple confirmation
      _showSimpleDeleteDialog(context, ref, cat);
    } else {
      // Has linked data — show safe deletion dialog
      _showSafeDeleteDialog(context, ref, cat, txnCount, bgtCount, recCount);
    }
  }

  void _showSimpleDeleteDialog(BuildContext context, WidgetRef ref, CategoryModel cat) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Category'),
        content: Text('Are you sure you want to delete "${cat.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(categoriesProvider.notifier).deleteCategory(cat.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSafeDeleteDialog(BuildContext context, WidgetRef ref, CategoryModel cat, int txnCount, int bgtCount, int recCount) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categories = ref.read(categoriesProvider);
    final sameTypeCategories = categories.where((c) => c.type == cat.type && c.id != cat.id).toList();
    String? selectedTargetId = sameTypeCategories.isNotEmpty ? sameTypeCategories.first.id : null;

    final parts = <String>[];
    if (txnCount > 0) parts.add('$txnCount transaction${txnCount > 1 ? "s" : ""}');
    if (bgtCount > 0) parts.add('$bgtCount budget${bgtCount > 1 ? "s" : ""}');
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
              Expanded(child: Text('Delete "${cat.name}"')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('This category has $summary.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700])),
                const SizedBox(height: 20),

                // Option 1: Move to another category
                if (sameTypeCategories.isNotEmpty) ...[
                  Text('Move to another category:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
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
                      items: sameTypeCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (v) => setDialogState(() => selectedTargetId = v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedTargetId != null ? () {
                        Navigator.pop(ctx);
                        ref.read(categoriesProvider.notifier).safeMoveAndDelete(cat.id, selectedTargetId!);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Moved $summary to new category'), backgroundColor: Colors.green),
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

                // Option 2: Delete everything
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      // Final confirmation
                      _showFinalDeleteConfirmation(context, ref, cat, summary);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('Delete Category & All Data'),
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

  void _showFinalDeleteConfirmation(BuildContext context, WidgetRef ref, CategoryModel cat, String summary) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Final Confirmation'),
          ],
        ),
        content: Text(
          'This will permanently delete "${cat.name}" and $summary.\n\nAccount balances will be reverted. This cannot be undone.',
          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(categoriesProvider.notifier).safeDeleteAll(cat.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('"${cat.name}" and all linked data deleted'), backgroundColor: Colors.red),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }
}
