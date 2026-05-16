import 'package:hive/hive.dart';
import 'package:money_management/data/models/transaction_model.dart';

class TransactionRepository {
  final Box<TransactionModel> _transactionBox;

  TransactionRepository(this._transactionBox);

  List<TransactionModel> getTransactions() {
    final transactions = _transactionBox.values.toList();
    transactions.sort((a, b) => b.date.compareTo(a.date));
    return transactions;
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _transactionBox.put(transaction.id, transaction);
  }

  Future<void> deleteTransaction(String id) async {
    await _transactionBox.delete(id);
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _transactionBox.put(transaction.id, transaction);
  }

  List<TransactionModel> getTransactionsByAccount(String accountId) {
    return _transactionBox.values
        .where((t) => t.accountId == accountId || t.toAccountId == accountId)
        .toList();
  }
}

