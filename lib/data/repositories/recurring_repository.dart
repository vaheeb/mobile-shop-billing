import 'package:hive/hive.dart';
import '../models/recurring_model.dart';

class RecurringRepository {
  final Box<RecurringTransactionModel> _box;

  RecurringRepository(this._box);

  List<RecurringTransactionModel> getAll() {
    final list = _box.values.toList();
    list.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return list;
  }

  List<RecurringTransactionModel> getActive() {
    return _box.values.where((r) => r.isActive).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  List<RecurringTransactionModel> getDue() {
    final now = DateTime.now();
    return getActive().where((r) => !r.nextDueDate.isAfter(now)).toList();
  }

  Future<void> add(RecurringTransactionModel entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> update(RecurringTransactionModel entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  RecurringTransactionModel? getById(String id) {
    return _box.get(id);
  }

  Future<void> advanceNextDueDate(String id) async {
    final entry = _box.get(id);
    if (entry == null) return;

    entry.nextDueDate = entry.getNextOccurrence();

    // Deactivate if past end date
    if (entry.endDate != null && entry.nextDueDate.isAfter(entry.endDate!)) {
      entry.isActive = false;
    }

    await entry.save();
  }
}
