import 'package:hive/hive.dart';
import '../models/account_model.dart';
import '../models/enums.dart';

class AccountRepository {
  final Box<AccountModel> _accountBox;

  AccountRepository(this._accountBox) {
    _initDefaults();
    _migrateToFixedIds();
  }

  static const defaultCashId = 'default_cash';
  static const defaultBankId = 'default_bank';

  void _initDefaults() {
    if (_accountBox.isEmpty) {
      final defaultAccounts = [
        AccountModel(id: defaultCashId, name: 'Cash', type: AccountType.cash, balance: 0.0),
        AccountModel(id: defaultBankId, name: 'Bank Wallet', type: AccountType.bank, balance: 0.0),
      ];

      for (var account in defaultAccounts) {
        _accountBox.put(account.id, account);
      }
    }
  }

  /// Migrate old random-UUID default accounts to fixed IDs.
  void _migrateToFixedIds() {
    if (_accountBox.get(defaultCashId) != null && _accountBox.get(defaultBankId) != null) return;

    final allAccounts = _accountBox.values.toList();

    // Find first cash-type account that isn't already the fixed ID
    if (_accountBox.get(defaultCashId) == null) {
      final cashAcc = allAccounts.where((a) => a.id != defaultCashId && (a.type == AccountType.cash || a.name.toLowerCase().contains('cash'))).firstOrNull;
      if (cashAcc != null) {
        _accountBox.put(defaultCashId, AccountModel(id: defaultCashId, name: cashAcc.name, type: cashAcc.type, balance: cashAcc.balance, limit: cashAcc.limit, statementDay: cashAcc.statementDay, dueDay: cashAcc.dueDay));
        _accountBox.delete(cashAcc.id);
      }
    }

    // Find first bank-type account that isn't already the fixed ID
    if (_accountBox.get(defaultBankId) == null) {
      final bankAcc = allAccounts.where((a) => a.id != defaultBankId && a.id != defaultCashId && (a.type == AccountType.bank || a.name.toLowerCase().contains('bank'))).firstOrNull;
      if (bankAcc != null) {
        _accountBox.put(defaultBankId, AccountModel(id: defaultBankId, name: bankAcc.name, type: bankAcc.type, balance: bankAcc.balance, limit: bankAcc.limit, statementDay: bankAcc.statementDay, dueDay: bankAcc.dueDay));
        _accountBox.delete(bankAcc.id);
      }
    }
  }

  static bool isDefaultAccount(String id) => id == defaultCashId || id == defaultBankId;

  List<AccountModel> getAccounts() {
    return _accountBox.values.toList();
  }

  Future<void> addAccount(AccountModel account) async {
    await _accountBox.put(account.id, account);
  }

  Future<void> deleteAccount(String id) async {
    await _accountBox.delete(id);
  }

  Future<void> updateAccount(AccountModel account) async {
    await _accountBox.put(account.id, account);
  }

  Future<void> updateBalance(String id, double delta) async {
    final account = _accountBox.get(id);
    if (account != null) {
      account.balance += delta;
      // Use explicit put() instead of save() for reliable persistence
      await _accountBox.put(id, account);
    }
  }
}

