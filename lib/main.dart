import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/budget_model.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/notification_model.dart';
import 'package:money_management/core/theme/app_theme.dart';
import 'package:money_management/presentation/screens/main_shell.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/screens/login_screen.dart';
import 'package:money_management/presentation/providers/providers.dart';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';
import 'package:money_management/data/services/backup_service.dart';
import 'package:money_management/data/services/notification_service.dart';
import 'package:money_management/data/services/background_tasks.dart';
import 'package:money_management/data/services/widget_service.dart';
import 'package:money_management/presentation/screens/splash_screen.dart';
import 'package:money_management/presentation/screens/onboarding_screen.dart';

/// Derive a clean prefix from email: "user@gmail.com" → "user_gmail_com"
String userPrefix(String email) {
  return email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
}

/// Get the current user prefix from settings, or empty string if not logged in
String getCurrentPrefix() {
  final settings = Hive.box('settings');
  final email = settings.get('currentUserEmail') as String?;
  if (email == null || email.isEmpty) return '';
  return userPrefix(email);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Google SignIn Init
  await GoogleSignIn.instance.initialize();

  await Hive.initFlutter();

  // Register Enums first
  Hive.registerAdapter(AccountTypeAdapter());
  Hive.registerAdapter(TransactionTypeAdapter());
  Hive.registerAdapter(DebtTypeAdapter());
  Hive.registerAdapter(RecurrenceFrequencyAdapter());
  Hive.registerAdapter(RecurrenceModeAdapter());

  // Register Models
  Hive.registerAdapter(CategoryModelAdapter());
  Hive.registerAdapter(AccountModelAdapter());
  Hive.registerAdapter(TransactionModelAdapter());
  Hive.registerAdapter(BudgetModelAdapter());
  Hive.registerAdapter(DebtModelAdapter());
  Hive.registerAdapter(WorkspaceModelAdapter());
  Hive.registerAdapter(RecurringTransactionModelAdapter());
  Hive.registerAdapter(NotificationTypeAdapter());
  Hive.registerAdapter(InAppNotificationModelAdapter());

  // Open global settings box (shared across all users — only stores theme, currency, login state)
  await Hive.openBox('settings');

  // If user is already logged in, open their data boxes
  final settings = Hive.box('settings');
  final isLoggedIn = settings.get('isLoggedIn', defaultValue: false) as bool;
  final prefix = getCurrentPrefix();

  if (isLoggedIn && prefix.isNotEmpty) {
    await openUserBoxes(prefix);
  }

  // Initialize notifications and background tasks
  await NotificationService.init();
  await registerBackgroundTasks();

  runApp(const ProviderScope(child: MyApp()));
}

/// Open the workspaces box + active workspace data boxes for a user
Future<void> openUserBoxes(String prefix) async {
  // Open user's workspaces box
  await Hive.openBox<WorkspaceModel>('ws_$prefix');

  // Ensure default workspace exists
  final wsBox = Hive.box<WorkspaceModel>('ws_$prefix');
  if (wsBox.isEmpty) {
    await wsBox.put('personal', WorkspaceModel(
      id: 'personal',
      name: 'Personal',
      createdAt: DateTime.now(),
      isDefault: true,
    ));
  }

  // Open active workspace data boxes
  final settings = Hive.box('settings');
  final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
  await openWorkspaceBoxes(prefix, activeId);
}

/// Open the 5 data boxes for a specific workspace under a user prefix
Future<void> openWorkspaceBoxes(String prefix, String workspaceId) async {
  await Hive.openBox<CategoryModel>('cat_${prefix}_$workspaceId');
  await Hive.openBox<AccountModel>('acc_${prefix}_$workspaceId');
  await Hive.openBox<TransactionModel>('txn_${prefix}_$workspaceId');
  await Hive.openBox<BudgetModel>('bgt_${prefix}_$workspaceId');
  await Hive.openBox<DebtModel>('dbt_${prefix}_$workspaceId');
  await Hive.openBox<RecurringTransactionModel>('rec_${prefix}_$workspaceId');
  await Hive.openBox<InAppNotificationModel>('ntf_${prefix}_$workspaceId');
}

/// Close workspace data boxes
Future<void> closeWorkspaceBoxes(String prefix, String workspaceId) async {
  final boxNames = [
    'cat_${prefix}_$workspaceId',
    'acc_${prefix}_$workspaceId',
    'txn_${prefix}_$workspaceId',
    'bgt_${prefix}_$workspaceId',
    'dbt_${prefix}_$workspaceId',
    'rec_${prefix}_$workspaceId',
    'ntf_${prefix}_$workspaceId',
  ];
  for (final name in boxNames) {
    try {
      if (Hive.isBoxOpen(name)) await Hive.box(name).close();
    } catch (_) {}
  }
}

/// Close ALL open Hive boxes for a user (all workspaces + metadata)
Future<void> closeAllUserBoxes(String prefix) async {
  // Close workspaces box
  try {
    final wsBox = 'ws_$prefix';
    if (Hive.isBoxOpen(wsBox)) {
      // Get all workspace IDs before closing
      final workspaces = Hive.box<WorkspaceModel>(wsBox).values.toList();
      for (final ws in workspaces) {
        await closeWorkspaceBoxes(prefix, ws.id);
      }
      await Hive.box<WorkspaceModel>(wsBox).close();
    }
  } catch (_) {}
}

/// Called after Google Sign-In. Sets up the user's data boxes.
/// Returns true if this is a new/different user (providers need refresh).
Future<bool> handleUserLogin(String email) async {
  final settings = Hive.box('settings');
  final previousEmail = settings.get('currentUserEmail') as String?;
  final newPrefix = userPrefix(email);

  // Close previous user's boxes if switching users
  if (previousEmail != null && previousEmail != email) {
    final oldPrefix = userPrefix(previousEmail);
    await closeAllUserBoxes(oldPrefix);
  }

  // Store current user
  await settings.put('currentUserEmail', email);

  // Open this user's boxes (each user has separate boxes, no wiping needed)
  await openUserBoxes(newPrefix);

  // Return true if this is a different user than before
  return previousEmail != null && previousEmail != email;
}

/// Delete all data boxes for a specific workspace under current user
Future<void> deleteWorkspaceData(String prefix, String workspaceId) async {
  await closeWorkspaceBoxes(prefix, workspaceId);
  try {
    await Hive.deleteBoxFromDisk('cat_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('acc_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('txn_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('bgt_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('dbt_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('rec_${prefix}_$workspaceId');
    await Hive.deleteBoxFromDisk('ntf_${prefix}_$workspaceId');
  } catch (_) {}
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeProvider);
    final isLoggedIn = ref.watch(authProvider);

    return MaterialApp(
      title: 'Expense Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: _showSplash
          ? SplashScreen(onComplete: () => setState(() => _showSplash = false))
          : (isLoggedIn ? const _BackupCheckWrapper() : const LoginScreen()),
    );
  }
}

class _BackupCheckWrapper extends ConsumerStatefulWidget {
  const _BackupCheckWrapper();

  @override
  ConsumerState<_BackupCheckWrapper> createState() => _BackupCheckWrapperState();
}

class _BackupCheckWrapperState extends ConsumerState<_BackupCheckWrapper> with WidgetsBindingObserver {
  bool _checked = false;
  bool _showOnboarding = false;
  bool _isLocked = false;
  bool _isAuthenticating = false;
  bool _wasPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final settings = Hive.box('settings');

    // Check if app lock is enabled
    final appLockEnabled = settings.get('appLockEnabled', defaultValue: false) as bool;
    if (appLockEnabled) {
      _isLocked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }

    final hasSeen = settings.get('hasSeenOnboarding', defaultValue: false) as bool;
    if (!hasSeen) {
      // Check if this is truly a new user (no existing transactions)
      // so existing users updating the app don't see onboarding
      try {
        final email = settings.get('currentUserEmail') as String?;
        if (email != null) {
          final prefix = userPrefix(email);
          final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
          final txnBoxName = 'txn_${prefix}_$activeId';
          final hasData = Hive.isBoxOpen(txnBoxName) && Hive.box<TransactionModel>(txnBoxName).isNotEmpty;
          if (hasData) {
            // Existing user — skip onboarding and mark as seen
            settings.put('hasSeenOnboarding', true);
            _showOnboarding = false;
          } else {
            _showOnboarding = true;
          }
        } else {
          _showOnboarding = true;
        }
      } catch (_) {
        _showOnboarding = true;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isLocked) _checkBackup();
    });
    WidgetService.updateWidgets();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      // Re-lock on resume if app lock is enabled
      final appLockEnabled = Hive.box('settings').get('appLockEnabled', defaultValue: false) as bool;
      if (appLockEnabled && !_isLocked) {
        setState(() => _isLocked = true);
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    _isAuthenticating = true;

    try {
      final localAuth = LocalAuthentication();
      final authenticated = await localAuth.authenticate(
        localizedReason: 'Unlock Expense Manager',
        biometricOnly: false,
      );

      if (authenticated && mounted) {
        setState(() => _isLocked = false);
        _checkBackup();
      }
    } catch (e) {
      debugPrint('App lock auth error: $e');
    } finally {
      _isAuthenticating = false;
    }
  }

  void _completeOnboarding() {
    Hive.box('settings').put('hasSeenOnboarding', true);
    setState(() => _showOnboarding = false);
  }

  Future<void> _checkBackup() async {
    if (_checked) return;
    _checked = true;

    final user = ref.read(userProvider);
    if (user == null) return;

    try {
      // Check if this is a new device (no transactions)
      final prefix = userPrefix(user.email);
      final activeId = Hive.box('settings').get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      final txnBoxName = 'txn_${prefix}_$activeId';
      final hasData = Hive.isBoxOpen(txnBoxName) && Hive.box<TransactionModel>(txnBoxName).isNotEmpty;

      if (!hasData) {
        // Check if user already chose to start fresh — skip restore dialog
        final skippedRestore = Hive.box('settings').get('skippedRestore', defaultValue: false) as bool;
        if (!skippedRestore) {
          // New device — check if cloud backup exists
          final backupExists = await BackupService.checkBackupExists(user.email);
          if (backupExists && mounted) {
            _showRestoreDialog(user);
            return;
          }
        }
      }

      // Existing device — check if auto-backup is due based on frequency
      final settings = Hive.box('settings');
      final frequencyDays = settings.get('backupFrequencyDays', defaultValue: 1) as int;
      if (frequencyDays == 0) return; // Manual only — no reminder

      final lastBackup = settings.get('lastBackupAt') as String?;
      bool isDue = true;
      if (lastBackup != null) {
        final dt = DateTime.tryParse(lastBackup);
        if (dt != null) {
          isDue = DateTime.now().difference(dt).inDays >= frequencyDays;
        }
      }

      if (isDue && mounted) {
        _showBackupDialog(user);
      }
    } catch (_) {}
  }

  void _showRestoreDialog(UserModel user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.cloud_download_rounded, color: Colors.green),
            SizedBox(width: 10),
            Expanded(child: Text('Backup Found')),
          ],
        ),
        content: const Text('We found your data in the cloud. Would you like to restore it?'),
        actions: [
          TextButton(
            onPressed: () {
              Hive.box('settings').put('skippedRestore', true);
              Navigator.pop(ctx);
            },
            child: const Text('Start Fresh'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Restoring your data...')),
              );
              final result = await BackupService.performRestore(user.email);
              if (mounted) {
                // Refresh all providers
                ref.invalidate(workspaceListProvider);
                ref.invalidate(activeWorkspaceProvider);
                ref.invalidate(categoriesProvider);
                ref.invalidate(accountsProvider);
                ref.invalidate(transactionsProvider);
                ref.invalidate(budgetsProvider);
                ref.invalidate(debtsProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(result.message),
                    backgroundColor: result.success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  void _showBackupDialog(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.cloud_upload_rounded, color: Colors.blue),
            SizedBox(width: 10),
            Text('Backup Reminder'),
          ],
        ),
        content: const Text("You haven't backed up your data today. Would you like to backup now?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final result = await BackupService.performBackup(user.email, user.name);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(result.message),
                    backgroundColor: result.success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Backup Now'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLocked) {
      return _buildLockScreen(context);
    }
    if (_showOnboarding) {
      return OnboardingScreen(onComplete: _completeOnboarding);
    }
    return const MainShell();
  }

  Widget _buildLockScreen(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Expense Manager',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Authenticate to access your data',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _isAuthenticating ? null : _authenticate,
              icon: const Icon(Icons.fingerprint_rounded, size: 24),
              label: Text(
                _isAuthenticating ? 'Verifying...' : 'Unlock',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 8,
                shadowColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
