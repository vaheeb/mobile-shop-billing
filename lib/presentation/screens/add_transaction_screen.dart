import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/core/theme/app_theme.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/widgets/add_category_bottom_sheet.dart';

class AddTransactionBottomSheet extends ConsumerStatefulWidget {
  final TransactionType initialType;
  final TransactionModel? initialTransaction;
  
  const AddTransactionBottomSheet({
    super.key, 
    this.initialType = TransactionType.expense,
    this.initialTransaction,
  });

  @override
  ConsumerState<AddTransactionBottomSheet> createState() => _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends ConsumerState<AddTransactionBottomSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late TransactionType _selectedType;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _amountController.text = tx.amount.toString();
      _noteController.text = tx.note ?? '';
      _selectedType = tx.type;
      _selectedCategoryId = tx.categoryId;
      _selectedAccountId = tx.accountId;
      _selectedToAccountId = tx.toAccountId;
      _selectedDate = tx.date;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final accounts = ref.read(accountsProvider);
        if (accounts.isNotEmpty) {
          setState(() {
            _selectedAccountId = accounts.first.id;
            if (accounts.length > 1) _selectedToAccountId = accounts[1].id;
          });
        }
      });
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.orange.shade400, size: 28),
            const SizedBox(width: 12),
            const Text('Missing Info', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message, style: const TextStyle(fontSize: 15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OKAY', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  void _save() {
    bool isInvalid = _amountController.text.isEmpty || 
                    _selectedAccountId == null || 
                    (_selectedType != TransactionType.transfer && _selectedCategoryId == null) ||
                    (_selectedType == TransactionType.transfer && _selectedToAccountId == null);

    if (isInvalid) {
       HapticFeedback.vibrate();
       if (_amountController.text.isEmpty) {
         _showErrorDialog('Please enter a transaction amount first.');
       } else if (_selectedAccountId == null) {
         _showErrorDialog('Please select an account to continue.');
       } else if (_selectedType == TransactionType.transfer && _selectedToAccountId == null) {
         _showErrorDialog('Please select the destination account for this transfer.');
       } else {
         _showErrorDialog('Please select a category for this transaction.');
       }
       return;
    }

    final newTx = TransactionModel(
      id: widget.initialTransaction?.id ?? const Uuid().v4(),
      amount: double.parse(_amountController.text),
      type: _selectedType,
      categoryId: _selectedCategoryId ?? '',
      accountId: _selectedAccountId!,
      toAccountId: _selectedToAccountId,
      date: _selectedDate,
      note: _noteController.text,
    );

    if (widget.initialTransaction != null) {
      ref.read(transactionsProvider.notifier).updateTransaction(widget.initialTransaction!, newTx);
    } else {
      ref.read(transactionsProvider.notifier).addTransaction(newTx);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final accounts = ref.watch(accountsProvider);
    final currency = ref.watch(currencyProvider);
    final filteredCategories = categories.where((c) => c.type == _selectedType).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final backgroundColor = isDark ? const Color(0xFF1E2135) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[800] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.initialTransaction != null ? 'Edit Transaction' : 'New Transaction', 
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: fieldColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _TypeButton(
                    label: 'Expense',
                    isSelected: _selectedType == TransactionType.expense,
                    onTap: () => setState(() {
                      _selectedType = TransactionType.expense;
                      _selectedCategoryId = null;
                    }),
                    color: AppTheme.expenseColor,
                  ),
                  _TypeButton(
                    label: 'Income',
                    isSelected: _selectedType == TransactionType.income,
                    onTap: () => setState(() {
                      _selectedType = TransactionType.income;
                      _selectedCategoryId = null;
                    }),
                    color: AppTheme.incomeColor,
                  ),
                  _TypeButton(
                    label: 'Transfer',
                    isSelected: _selectedType == TransactionType.transfer,
                    onTap: () => setState(() {
                      _selectedType = TransactionType.transfer;
                      _selectedCategoryId = null;
                    }),
                    color: AppTheme.transferColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Amount', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.grey[400] : Colors.grey)),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: textColor),
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
              decoration: InputDecoration(
                counterText: '',
                prefixText: '$currency ',
                prefixStyle: TextStyle(color: textColor, fontSize: 32, fontWeight: FontWeight.bold),
                hintText: '0.00',
                border: InputBorder.none,
                hintStyle: TextStyle(color: isDark ? Colors.grey[700] : Colors.grey[300]),
              ),
            ),
            Divider(color: isDark ? Colors.grey[800] : null),
            const SizedBox(height: 16),
            _buildDropdown(
              label: _selectedType == TransactionType.transfer ? 'From Account' : 'Account',
              value: _selectedAccountId,
              items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, style: TextStyle(color: textColor)))).toList(),
              onChanged: (v) => setState(() => _selectedAccountId = v),
              icon: Icons.account_balance_wallet_rounded,
              fieldColor: fieldColor,
              textColor: textColor,
            ),
            if (_selectedType == TransactionType.transfer) ...[
              const SizedBox(height: 16),
              _buildDropdown(
                label: 'To Account',
                value: _selectedToAccountId,
                items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, style: TextStyle(color: textColor)))).toList(),
                onChanged: (v) => setState(() => _selectedToAccountId = v),
                icon: Icons.account_balance_wallet_rounded,
                fieldColor: fieldColor,
                textColor: textColor,
              ),
            ] else ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Category', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.grey[400] : Colors.grey)),
                  TextButton.icon(
                    onPressed: () => _showAddCategory(context),
                    label: const Text('Add Category', style: TextStyle(fontSize: 12)),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (filteredCategories.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('No categories for this type', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                  ),
                )
              else
                SizedBox(
                  height: 180,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, 
                      mainAxisSpacing: 10, 
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.8,
                    ),
                    itemCount: filteredCategories.length,
                    itemBuilder: (context, i) {
                      final c = filteredCategories[i];
                      final isSelected = _selectedCategoryId == c.id;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedCategoryId = c.id);
                          HapticFeedback.selectionClick();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: isSelected ? Theme.of(context).colorScheme.primary : fieldColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                IconData(c.iconCode, fontFamily: c.iconFamily), 
                                size: 20, 
                                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                c.name, 
                                style: TextStyle(
                                  fontSize: 11, 
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
            const SizedBox(height: 24),
            _buildPickers(fieldColor, textColor),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              style: TextStyle(color: textColor),
              maxLength: 100,
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Note (Optional)',
                labelStyle: TextStyle(color: Colors.grey[500]),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                filled: true,
                fillColor: fieldColor,
                prefixIcon: Icon(Icons.notes_rounded, color: Colors.grey[500]),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedType == TransactionType.expense 
                      ? AppTheme.expenseColor 
                      : (_selectedType == TransactionType.income ? AppTheme.incomeColor : AppTheme.transferColor),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                child: const Text('Save Transaction', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCategory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddCategoryBottomSheet(),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    required IconData icon,
    required Color fieldColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: fieldColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              dropdownColor: fieldColor,
              hint: Text('Select ${label.isEmpty ? 'Category' : label}', style: TextStyle(color: Colors.grey[500])),
              items: items,
              onChanged: onChanged,
              icon: Icon(icon, color: Colors.grey[500]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPickers(Color fieldColor, Color textColor) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (date != null) setState(() => _selectedDate = date);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 18, color: Colors.grey[500]),
                  const SizedBox(width: 10),
                  Text(DateFormat('MMM dd, yyyy').format(_selectedDate), style: TextStyle(color: textColor)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color color;

  const _TypeButton({required this.label, required this.isSelected, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
