import 'package:hive/hive.dart';
import '../models/debt_model.dart';

class DebtRepository {
  final Box<DebtModel> _debtBox;

  DebtRepository(this._debtBox);

  List<DebtModel> getDebts() {
    return _debtBox.values.toList();
  }

  Future<void> addDebt(DebtModel debt) async {
    await _debtBox.put(debt.id, debt);
  }

  Future<void> deleteDebt(String id) async {
    await _debtBox.delete(id);
  }

  Future<void> updateDebt(DebtModel debt) async {
    await _debtBox.put(debt.id, debt);
  }
}
