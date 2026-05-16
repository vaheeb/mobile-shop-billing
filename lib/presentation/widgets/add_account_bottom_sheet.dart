import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/presentation/providers/providers.dart';

class AddAccountBottomSheet extends ConsumerStatefulWidget {
  final AccountModel? initialAccount;
  const AddAccountBottomSheet({super.key, this.initialAccount});

  @override
  ConsumerState<AddAccountBottomSheet> createState() => _AddAccountBottomSheetState();
}

class _AddAccountBottomSheetState extends ConsumerState<AddAccountBottomSheet> {
  late TextEditingController _nameController;
  late TextEditingController _balanceController;
  late TextEditingController _limitController;
  late TextEditingController _statementDayController;
  late TextEditingController _dueDayController;
  late AccountType _type;

  @override
  void initState() {
    super.initState();
    final acc = widget.initialAccount;
    _nameController = TextEditingController(text: acc?.name);
    
    double initialBalance = acc?.balance ?? 0;
    // If editing a CC, convert STORED available balance back to 'spent' for the user input
    if (acc != null && acc.type == AccountType.creditCard && acc.limit != null) {
      initialBalance = acc.limit! - acc.balance;
    }
    
    _balanceController = TextEditingController(text: acc != null ? initialBalance.toString() : '');
    _limitController = TextEditingController(text: acc?.limit?.toString() ?? '');
    _statementDayController = TextEditingController(text: acc?.statementDay?.toString() ?? '');
    _dueDayController = TextEditingController(text: acc?.dueDay?.toString() ?? '');
    _type = acc?.type ?? AccountType.bank;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _limitController.dispose();
    _statementDayController.dispose();
    _dueDayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF1E2135) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Add New Account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              autofocus: true,
              style: TextStyle(color: textColor),
              maxLength: 30,
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Account Name',
                labelStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.badge_rounded, color: Colors.grey[500]),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(color: textColor),
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
              decoration: InputDecoration(
                counterText: '',
                labelText: _type == AccountType.creditCard ? 'Current Amount Spent' : 'Initial Balance',
                labelStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.account_balance_wallet_rounded, color: Colors.grey[500]),
              ),
            ),
            const SizedBox(height: 24),
            Text('Account Type', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _TypeTab(
                    label: 'Bank',
                    icon: Icons.account_balance_rounded,
                    isSelected: _type == AccountType.bank,
                    onTap: () => setState(() => _type = AccountType.bank),
                    color: Colors.blue,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 12),
                  _TypeTab(
                    label: 'Cash',
                    icon: Icons.payments_rounded,
                    isSelected: _type == AccountType.cash,
                    onTap: () => setState(() => _type = AccountType.cash),
                    color: Colors.green,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 12),
                  _TypeTab(
                    label: 'Wallet',
                    icon: Icons.wallet_rounded,
                    isSelected: _type == AccountType.wallet,
                    onTap: () => setState(() => _type = AccountType.wallet),
                    color: Colors.purple,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 12),
                  _TypeTab(
                    label: 'Credit',
                    icon: Icons.credit_card_rounded,
                    isSelected: _type == AccountType.creditCard,
                    onTap: () => setState(() => _type = AccountType.creditCard),
                    color: Colors.orange,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            if (_type == AccountType.creditCard) ...[
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 24),
              Text('Card Details', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
              const SizedBox(height: 16),
              TextField(
                controller: _limitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: textColor),
                maxLength: 12,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                decoration: InputDecoration(
                  counterText: '',
                  labelText: 'Credit Limit',
                  labelStyle: TextStyle(color: Colors.grey[500]),
                  filled: true,
                  fillColor: fieldColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  prefixIcon: Icon(Icons.speed_rounded, color: Colors.grey[500]),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _statementDayController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      maxLength: 2,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        counterText: '',
                        labelText: 'Statement Day',
                        hintText: '15',
                        labelStyle: TextStyle(color: Colors.grey[500]),
                        filled: true,
                        fillColor: fieldColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _dueDayController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      maxLength: 2,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        counterText: '',
                        labelText: 'Due Day',
                        hintText: '5',
                        labelStyle: TextStyle(color: Colors.grey[500]),
                        filled: true,
                        fillColor: fieldColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  if (_nameController.text.isEmpty || _balanceController.text.isEmpty) return;
                  
                  final limitValue = double.tryParse(_limitController.text) ?? 0;
                  var balanceValue = double.tryParse(_balanceController.text) ?? 0;
                  
                  // For Credit Cards, stored balance is AVAILABLE CREDIT (Limit - Spent)
                  if (_type == AccountType.creditCard && limitValue > 0) {
                    balanceValue = limitValue - balanceValue;
                  }
                  
                  if (widget.initialAccount != null) {
                    final acc = widget.initialAccount!;
                    acc.name = _nameController.text;
                    acc.balance = balanceValue;
                    acc.limit = limitValue > 0 ? limitValue : null;
                    acc.statementDay = int.tryParse(_statementDayController.text);
                    acc.dueDay = int.tryParse(_dueDayController.text);
                    acc.type = _type;
                    ref.read(accountsProvider.notifier).updateAccount(acc);
                  } else {
                    final account = AccountModel(
                      id: const Uuid().v4(),
                      name: _nameController.text,
                      type: _type,
                      balance: balanceValue,
                      limit: limitValue > 0 ? limitValue : null,
                      statementDay: int.tryParse(_statementDayController.text),
                      dueDay: int.tryParse(_dueDayController.text),
                    );
                    ref.read(accountsProvider.notifier).addAccount(account);
                  }
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  widget.initialAccount != null 
                    ? 'Update Account' 
                    : (_type == AccountType.creditCard ? 'Link Card' : 'Create Account'), 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                ),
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
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final Color color;
  final bool isDark;

  const _TypeTab({required this.label, required this.icon, required this.isSelected, required this.onTap, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 85,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: isDark ? 0.2 : 0.1) : (isDark ? const Color(0xFF2A2E44) : Colors.grey[50]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? color : Colors.transparent),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 20),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
