import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';

class AddRecurringBottomSheet extends ConsumerStatefulWidget {
  final RecurringTransactionModel? initial;
  const AddRecurringBottomSheet({super.key, this.initial});

  @override
  ConsumerState<AddRecurringBottomSheet> createState() => _AddRecurringBottomSheetState();
}

class _AddRecurringBottomSheetState extends ConsumerState<AddRecurringBottomSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _customDaysController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  RecurrenceFrequency _frequency = RecurrenceFrequency.monthly;
  RecurrenceMode _mode = RecurrenceMode.smart;
  String? _categoryId;
  String? _accountId;
  // Normalized to midnight — time-of-day is stored separately in dueTimeMinutes
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  DateTime? _endDate;
  TimeOfDay? _dueTime;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      final r = widget.initial!;
      _nameController.text = r.name;
      _amountController.text = r.amount.toStringAsFixed(2);
      _type = r.type;
      _frequency = r.frequency;
      _mode = r.mode;
      _categoryId = r.categoryId;
      _accountId = r.accountId;
      // Normalize to date-only (time stored separately)
      _startDate = DateTime(r.nextDueDate.year, r.nextDueDate.month, r.nextDueDate.day);
      _endDate = r.endDate;
      _noteController.text = r.note ?? '';
      _dueTime = r.dueTime;
      if (r.customDays != null) _customDaysController.text = r.customDays.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _customDaysController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final amount = _amountController.text.trim();

    if (name.isEmpty) {
      _showError('Please enter a name');
      return;
    }
    if (amount.isEmpty || (double.tryParse(amount) ?? 0) <= 0) {
      _showError('Please enter a valid amount');
      return;
    }
    if (_accountId == null) {
      _showError('Please select an account');
      return;
    }
    if (_type != TransactionType.transfer && _categoryId == null) {
      _showError('Please select a category');
      return;
    }

    final entry = RecurringTransactionModel(
      id: widget.initial?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      amount: double.tryParse(_amountController.text) ?? 0,
      type: _type,
      categoryId: _categoryId ?? '',
      accountId: _accountId!,
      frequency: _frequency,
      customDays: _frequency == RecurrenceFrequency.custom ? (int.tryParse(_customDaysController.text) ?? 1) : null,
      nextDueDate: _startDate,
      endDate: _endDate,
      mode: _mode,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
      dueTimeMinutes: _dueTime != null ? _dueTime!.hour * 60 + _dueTime!.minute : null,
    );

    if (widget.initial != null) {
      await ref.read(recurringProvider.notifier).update(entry);
    } else {
      await ref.read(recurringProvider.notifier).add(entry);
    }

    if (mounted) Navigator.pop(context);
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
    final backgroundColor = isDark ? const Color(0xFF1E2135) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;
    final categories = ref.watch(categoriesProvider).where((c) => c.type == _type).toList();
    final accounts = ref.watch(accountsProvider);
    final currency = ref.watch(currencyProvider);

    // Auto-select first category / account if none selected
    if (_categoryId == null && categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }
    if (_accountId == null && accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.initial != null ? 'Edit Recurring' : 'New Recurring', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),

            // Type toggle
            const SizedBox(height: 16),
            Row(
              children: [
                _typeChip('Income', TransactionType.income, Colors.green, isDark),
                const SizedBox(width: 12),
                _typeChip('Expense', TransactionType.expense, Colors.red, isDark),
              ],
            ),

            // Name
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              maxLength: 40,
              decoration: InputDecoration(counterText: '', labelText: 'Name (e.g., Salary, Netflix, Rent)', labelStyle: TextStyle(color: Colors.grey[500]), filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), prefixIcon: Icon(Icons.label_rounded, color: Colors.grey[500])),
            ),

            // Amount
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(color: textColor),
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
              decoration: InputDecoration(counterText: '', labelText: 'Amount', labelStyle: TextStyle(color: Colors.grey[500]), filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), prefixIcon: Padding(padding: const EdgeInsets.only(left: 16, top: 12), child: Text(currency, style: TextStyle(color: Colors.grey[500], fontSize: 16)))),
            ),

            // Category
            const SizedBox(height: 12),
            Text('Category', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: categories.map((c) {
                  final selected = c.id == _categoryId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.name, style: TextStyle(color: selected ? Colors.white : textColor, fontSize: 13)),
                      selected: selected,
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: fieldColor,
                      onSelected: (_) => setState(() => _categoryId = c.id),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Account
            const SizedBox(height: 12),
            Text('Account', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: accounts.map((a) {
                  final selected = a.id == _accountId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(a.name, style: TextStyle(color: selected ? Colors.white : textColor, fontSize: 13)),
                      selected: selected,
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: fieldColor,
                      onSelected: (_) => setState(() => _accountId = a.id),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Frequency
            const SizedBox(height: 16),
            Text('Frequency', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: RecurrenceFrequency.values.map((f) {
                final labels = {'daily': 'Daily', 'weekly': 'Weekly', 'biweekly': 'Bi-weekly', 'monthly': 'Monthly', 'custom': 'Custom'};
                final selected = _frequency == f;
                return ChoiceChip(
                  label: Text(labels[f.name] ?? f.name, style: TextStyle(color: selected ? Colors.white : textColor, fontSize: 13)),
                  selected: selected,
                  selectedColor: Theme.of(context).colorScheme.primary,
                  backgroundColor: fieldColor,
                  onSelected: (_) => setState(() => _frequency = f),
                );
              }).toList(),
            ),

            if (_frequency == RecurrenceFrequency.custom) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _customDaysController,
                  keyboardType: TextInputType.number,
                  maxLength: 3,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(counterText: '', labelText: 'Every N days', filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                ),
              ),
            ],

            // Mode
            const SizedBox(height: 16),
            Text('Mode', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
            const SizedBox(height: 8),
            Row(
              children: [
                _modeChip('Smart', RecurrenceMode.smart, Icons.notifications_active_rounded, isDark),
                const SizedBox(width: 12),
                _modeChip('Auto', RecurrenceMode.auto, Icons.autorenew_rounded, isDark),
              ],
            ),
            Text(
              _mode == RecurrenceMode.smart ? 'Notifies you to confirm before adding' : 'Automatically adds the transaction',
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),

            // Start date
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _datePicker(context, 'Start Date', _startDate, (d) => setState(() => _startDate = d), isDark, fieldColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _datePicker(context, 'End Date (Optional)', _endDate, (d) => setState(() => _endDate = d), isDark, fieldColor),
                ),
              ],
            ),

            // Time (Optional)
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _dueTime ?? TimeOfDay.now(),
                );
                if (picked != null) setState(() => _dueTime = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Icon(Icons.access_time_rounded, size: 16, color: _dueTime != null ? Theme.of(context).colorScheme.primary : Colors.grey[500]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _dueTime != null ? _dueTime!.format(context) : 'Due Time (Optional)',
                        style: TextStyle(fontSize: 13, color: _dueTime != null ? textColor : Colors.grey[500]),
                      ),
                    ),
                    if (_dueTime != null)
                      GestureDetector(
                        onTap: () => setState(() => _dueTime = null),
                        child: Icon(Icons.close_rounded, size: 16, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ),
            ),

            // Note
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              style: TextStyle(color: textColor),
              maxLength: 100,
              decoration: InputDecoration(counterText: '', labelText: 'Note (Optional)', labelStyle: TextStyle(color: Colors.grey[500]), filled: true, fillColor: fieldColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
            ),

            // Save button
            const SizedBox(height: 24),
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
                child: Text(widget.initial != null ? 'Update' : 'Create Recurring', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String label, TransactionType type, Color color, bool isDark) {
    final selected = _type == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() { _type = type; _categoryId = null; }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: isDark ? 0.2 : 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : Colors.grey.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(color: selected ? color : Colors.grey, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
        ),
      ),
    );
  }

  Widget _modeChip(String label, RecurrenceMode mode, IconData icon, bool isDark) {
    final selected = _mode == mode;
    final color = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _mode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: isDark ? 0.2 : 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : Colors.grey.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? color : Colors.grey),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: selected ? color : Colors.grey, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datePicker(BuildContext context, String label, DateTime? date, ValueChanged<DateTime> onPicked, bool isDark, Color fieldColor) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (picked != null) onPicked(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 16, color: Colors.grey[500]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                date != null ? DateFormat('MMM dd, yyyy').format(date) : label,
                style: TextStyle(fontSize: 13, color: date != null ? (isDark ? Colors.white : Colors.black87) : Colors.grey[500]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
