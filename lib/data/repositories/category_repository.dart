import 'package:hive/hive.dart';
import '../models/category_model.dart';
import '../models/enums.dart';
import '../../core/category_defaults.dart';

class CategoryRepository {
  final Box<CategoryModel> _categoryBox;

  CategoryRepository(this._categoryBox) {
    _initDefaults();
  }

  void _initDefaults() {
    if (_categoryBox.isEmpty) {
      for (var cat in CategoryDefaults.allDefaults) {
        _categoryBox.put(cat.id, cat);
      }
    }
  }

  List<CategoryModel> getCategories() {
    return _categoryBox.values.toList();
  }

  Future<void> addCategory(CategoryModel category) async {
    await _categoryBox.put(category.id, category);
  }

  Future<void> deleteCategory(String id) async {
    await _categoryBox.delete(id);
  }

  /// Check if a category name already exists (case-insensitive, trimmed).
  /// [excludeId] allows excluding a specific category (for edit mode).
  bool isDuplicate(String name, TransactionType type, {String? excludeId}) {
    final normalized = name.trim().toLowerCase();
    return _categoryBox.values.any((c) =>
      c.name.trim().toLowerCase() == normalized &&
      c.type == type &&
      c.id != excludeId
    );
  }
}
