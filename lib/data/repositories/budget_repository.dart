import 'package:hive/hive.dart';
import 'package:money_management/data/models/budget_model.dart';

class BudgetRepository {
  final Box<BudgetModel> _budgetBox;

  BudgetRepository(this._budgetBox);

  List<BudgetModel> getBudgets() {
    return _budgetBox.values.toList();
  }

  Future<void> addBudget(BudgetModel budget) async {
    await _budgetBox.put(budget.id, budget);
  }

  Future<void> deleteBudget(String id) async {
    await _budgetBox.delete(id);
  }

  BudgetModel? getBudgetByCategory(String categoryId, DateTime month) {
    try {
      return _budgetBox.values.firstWhere(
        (b) => b.categoryId == categoryId && 
               b.month.month == month.month && 
               b.month.year == month.year
      );
    } catch (_) {
      return null;
    }
  }
}

