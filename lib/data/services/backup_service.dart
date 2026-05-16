import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/budget_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/main.dart' show openWorkspaceBoxes, closeWorkspaceBoxes, userPrefix;

class BackupService {
  static const String _baseUrl = 'https://bisque-raven-506993.hostingersite.com';
  static const String _apiKey = 'VBX_F1N_2026_s3cR3t_K3y_X9m2Q';

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'X-API-Key': _apiKey,
  };

  /// Check how many backups user has done today
  static Future<Map<String, dynamic>> checkStatus(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/status.php?email=${Uri.encodeComponent(email)}'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {'backups_today': 0, 'limit': 2};
    } catch (e) {
      debugPrint('Backup status check failed: $e');
      return {'backups_today': 0, 'limit': 2};
    }
  }

  /// Perform full backup of all workspaces
  static Future<BackupResult> performBackup(String email, String name) async {
    try {
      final prefix = userPrefix(email);
      final workspacesBox = Hive.box<WorkspaceModel>('ws_$prefix');
      final workspaces = workspacesBox.values.toList();

      // Collect data for all workspaces
      final Map<String, dynamic> workspaceData = {};
      final activeId = Hive.box('settings').get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;

      for (final ws in workspaces) {
        // Open boxes if not the active workspace
        final needsOpen = ws.id != activeId;
        if (needsOpen) {
          await openWorkspaceBoxes(prefix, ws.id);
        }

        try {
          workspaceData[ws.id] = {
            'categories': Hive.box<CategoryModel>('cat_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
            'accounts': Hive.box<AccountModel>('acc_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
            'transactions': Hive.box<TransactionModel>('txn_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
            'budgets': Hive.box<BudgetModel>('bgt_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
            'debts': Hive.box<DebtModel>('dbt_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
            'recurring': Hive.box<RecurringTransactionModel>('rec_${prefix}_${ws.id}').values.map((e) => e.toJson()).toList(),
          };
        } finally {
          if (needsOpen) {
            await closeWorkspaceBoxes(prefix, ws.id);
          }
        }
      }

      final payload = {
        'email': email,
        'name': name,
        'workspaces': workspaces.map((w) => w.toJson()).toList(),
        'data': workspaceData,
      };

      // Small random jitter (0–15 seconds) before hitting the server
      // to spread concurrent backup requests and avoid DB overload
      final jitter = Duration(seconds: Random().nextInt(16));
      await Future.delayed(jitter);

      final response = await http.post(
        Uri.parse('$_baseUrl/backup.php'),
        headers: _headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        // Save last backup time locally
        await Hive.box('settings').put('lastBackupAt', DateTime.now().toIso8601String());
        return BackupResult(success: true, message: body['message'] ?? 'Backup successful', remainingToday: body['remaining_today'] ?? 0);
      } else if (response.statusCode == 429) {
        return BackupResult(success: false, message: 'Daily backup limit reached (2/day). Try again tomorrow.');
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return BackupResult(success: false, message: body['error'] ?? 'Backup failed');
      }
    } catch (e) {
      debugPrint('Backup failed: $e');
      return BackupResult(success: false, message: 'Connection error: $e');
    }
  }

  /// Check if a cloud backup exists for this user
  static Future<bool> checkBackupExists(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/restore.php?email=${Uri.encodeComponent(email)}'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return body['exists'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('Backup check failed: $e');
      return false;
    }
  }

  /// Restore all data from cloud backup
  static Future<RestoreResult> performRestore(String email) async {
    try {
      final prefix = userPrefix(email);

      // Step 1: Download all data
      final response = await http.get(
        Uri.parse('$_baseUrl/restore.php?email=${Uri.encodeComponent(email)}'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        return RestoreResult(success: false, message: 'Server error');
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['exists'] != true) {
        return RestoreResult(success: false, message: 'No backup found for this account');
      }

      // Step 2: Parse all data in memory first (safety)
      final workspacesJson = (body['workspaces'] as List).cast<Map<String, dynamic>>();
      final dataJson = body['data'] as Map<String, dynamic>;

      final parsedWorkspaces = workspacesJson.map((j) => WorkspaceModel.fromJson(j)).toList();

      final Map<String, Map<String, List>> parsedData = {};
      for (final wsId in dataJson.keys) {
        final wsData = dataJson[wsId] as Map<String, dynamic>;
        parsedData[wsId] = {
          'categories': (wsData['categories'] as List).map((j) => CategoryModel.fromJson(j as Map<String, dynamic>)).toList(),
          'accounts': (wsData['accounts'] as List).map((j) => AccountModel.fromJson(j as Map<String, dynamic>)).toList(),
          'transactions': (wsData['transactions'] as List).map((j) => TransactionModel.fromJson(j as Map<String, dynamic>)).toList(),
          'budgets': (wsData['budgets'] as List).map((j) => BudgetModel.fromJson(j as Map<String, dynamic>)).toList(),
          'debts': (wsData['debts'] as List).map((j) => DebtModel.fromJson(j as Map<String, dynamic>)).toList(),
          'recurring': (wsData['recurring'] as List? ?? []).map((j) => RecurringTransactionModel.fromJson(j as Map<String, dynamic>)).toList(),
        };
      }

      // Step 3: Clear and repopulate workspaces box
      final wsBoxName = 'ws_$prefix';
      if (!Hive.isBoxOpen(wsBoxName)) await Hive.openBox<WorkspaceModel>(wsBoxName);
      final wsBox = Hive.box<WorkspaceModel>(wsBoxName);
      await wsBox.clear();
      for (final ws in parsedWorkspaces) {
        await wsBox.put(ws.id, ws);
      }

      // Step 4: Populate each workspace's data
      final settings = Hive.box('settings');
      String activeId = 'personal';

      for (final ws in parsedWorkspaces) {
        if (ws.isDefault) activeId = ws.id;

        await openWorkspaceBoxes(prefix, ws.id);

        final catBox = Hive.box<CategoryModel>('cat_${prefix}_${ws.id}');
        final accBox = Hive.box<AccountModel>('acc_${prefix}_${ws.id}');
        final txnBox = Hive.box<TransactionModel>('txn_${prefix}_${ws.id}');
        final bgtBox = Hive.box<BudgetModel>('bgt_${prefix}_${ws.id}');
        final dbtBox = Hive.box<DebtModel>('dbt_${prefix}_${ws.id}');
        final recBox = Hive.box<RecurringTransactionModel>('rec_${prefix}_${ws.id}');

        await catBox.clear();
        await accBox.clear();
        await txnBox.clear();
        await bgtBox.clear();
        await dbtBox.clear();
        await recBox.clear();

        final wsData = parsedData[ws.id];
        if (wsData != null) {
          for (final c in wsData['categories'] as List<CategoryModel>) { await catBox.put(c.id, c); }
          for (final a in wsData['accounts'] as List<AccountModel>) { await accBox.put(a.id, a); }
          for (final t in wsData['transactions'] as List<TransactionModel>) { await txnBox.put(t.id, t); }
          for (final b in wsData['budgets'] as List<BudgetModel>) { await bgtBox.put(b.id, b); }
          for (final d in wsData['debts'] as List<DebtModel>) { await dbtBox.put(d.id, d); }
          for (final r in wsData['recurring'] as List<RecurringTransactionModel>) { await recBox.put(r.id, r); }
        }

        // Close non-active workspace boxes
        if (ws.id != activeId) {
          await closeWorkspaceBoxes(prefix, ws.id);
        }
      }

      await settings.put('activeWorkspaceId_$prefix', activeId);
      await settings.put('lastRestoreAt', DateTime.now().toIso8601String());

      return RestoreResult(success: true, message: 'Data restored successfully!');
    } catch (e) {
      debugPrint('Restore failed: $e');
      return RestoreResult(success: false, message: 'Restore failed: $e');
    }
  }

  /// Delete all user data from the server permanently.
  static Future<BackupResult> deleteServerAccount(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/delete_account.php'),
        headers: _headers,
        body: jsonEncode({'email': email}),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return BackupResult(success: true, message: body['message'] ?? 'Account deleted');
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return BackupResult(success: false, message: body['error'] ?? 'Delete failed');
      }
    } catch (e) {
      debugPrint('Account deletion failed: $e');
      return BackupResult(success: false, message: 'Connection error: $e');
    }
  }
}

class BackupResult {
  final bool success;
  final String message;
  final int remainingToday;

  BackupResult({required this.success, required this.message, this.remainingToday = 0});
}

class RestoreResult {
  final bool success;
  final String message;

  RestoreResult({required this.success, required this.message});
}
