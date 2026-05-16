import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/presentation/providers/providers.dart';

class AddCategoryBottomSheet extends ConsumerStatefulWidget {
  final CategoryModel? initialCategory;
  const AddCategoryBottomSheet({super.key, this.initialCategory});

  @override
  ConsumerState<AddCategoryBottomSheet> createState() => _AddCategoryBottomSheetState();
}

class _AddCategoryBottomSheetState extends ConsumerState<AddCategoryBottomSheet> {
  final _nameController = TextEditingController();
  int _selectedIconCode = Icons.category_rounded.codePoint;
  String _selectedIconFamily = 'MaterialIcons';
  TransactionType _selectedType = TransactionType.expense;
  String? _errorText;

  bool get _isEditing => widget.initialCategory != null;

  final List<IconData> _availableIcons = [
    Icons.shopping_cart_rounded,
    Icons.restaurant_rounded,
    Icons.home_rounded,
    Icons.directions_car_rounded,
    Icons.medical_services_rounded,
    Icons.school_rounded,
    Icons.movie_rounded,
    Icons.fitness_center_rounded,
    Icons.flight_rounded,
    Icons.savings_rounded,
    Icons.payments_rounded,
    Icons.work_rounded,
    Icons.pets_rounded,
    Icons.celebration_rounded,
    Icons.electrical_services_rounded,
    Icons.subscriptions_rounded,
    Icons.receipt_long_rounded,
    Icons.local_gas_station_rounded,
    Icons.card_giftcard_rounded,
    Icons.volunteer_activism_rounded,
  ];

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final c = widget.initialCategory!;
      _nameController.text = c.name;
      _selectedIconCode = c.iconCode;
      _selectedIconFamily = c.iconFamily;
      _selectedType = c.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    // Check for duplicate name
    final isDuplicate = ref.read(categoryRepositoryProvider).isDuplicate(
      name,
      _selectedType,
      excludeId: _isEditing ? widget.initialCategory!.id : null,
    );

    if (isDuplicate) {
      setState(() => _errorText = 'Category "$name" already exists');
      return;
    }

    final category = CategoryModel(
      id: _isEditing ? widget.initialCategory!.id : const Uuid().v4(),
      name: name,
      type: _selectedType,
      iconCode: _selectedIconCode,
      iconFamily: _selectedIconFamily,
      isDefault: _isEditing ? widget.initialCategory!.isDefault : false,
    );

    try {
      await ref.read(categoriesProvider.notifier).addCategory(category);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save category: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF1E2135) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;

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
                Text(_isEditing ? 'Edit Category' : 'New Category', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              maxLength: 30,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Category Name',
                labelStyle: TextStyle(color: Colors.grey[500]),
                errorText: _errorText,
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(IconData(_selectedIconCode, fontFamily: _selectedIconFamily), color: Colors.grey[500]),
              ),
            ),
            const SizedBox(height: 24),
            Text('Category Type', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 12),
            Row(
              children: [
                _TypeChip(
                  label: 'Expense',
                  isSelected: _selectedType == TransactionType.expense,
                  onTap: _isEditing ? null : () => setState(() => _selectedType = TransactionType.expense),
                  color: Colors.red,
                  isDark: isDark,
                ),
                const SizedBox(width: 12),
                _TypeChip(
                  label: 'Income',
                  isSelected: _selectedType == TransactionType.income,
                  onTap: _isEditing ? null : () => setState(() => _selectedType = TransactionType.income),
                  color: Colors.green,
                  isDark: isDark,
                ),
              ],
            ),
            if (_isEditing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Type cannot be changed for existing categories', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              ),
            const SizedBox(height: 24),
            Text('Pick an Icon', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 10, crossAxisSpacing: 10),
                itemCount: _availableIcons.length,
                itemBuilder: (context, i) {
                  final icon = _availableIcons[i];
                  final isSelected = _selectedIconCode == icon.codePoint;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIconCode = icon.codePoint;
                        _selectedIconFamily = icon.fontFamily ?? 'MaterialIcons';
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? Theme.of(context).colorScheme.primary : fieldColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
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
                child: Text(_isEditing ? 'Save Changes' : 'Add Category', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final Color color;
  final bool isDark;

  const _TypeChip({required this.label, required this.isSelected, required this.onTap, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: isDark ? 0.2 : 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? color : Colors.grey,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
