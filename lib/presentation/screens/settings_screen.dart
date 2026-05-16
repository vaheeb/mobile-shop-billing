import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';
import 'package:money_management/data/services/backup_service.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/main.dart' show getCurrentPrefix, closeWorkspaceBoxes;
import '../providers/theme_provider.dart';
import '../providers/providers.dart';
import 'manage_categories_screen.dart';
import 'debts_screen.dart';
import 'manage_accounts_screen.dart';
import 'manage_workspaces_screen.dart';
import 'recurring_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    final isDark = ref.watch(themeProvider);

    final user = ref.watch(userProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Profile Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2135) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.grey.withValues(alpha: 0.1),
                    backgroundImage: user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
                    child: user?.photoUrl == null ? const Icon(Icons.person_rounded, size: 30) : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'User',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          user?.email ?? 'Not logged in',
                          style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildSection(
              context,
              title: 'General',
              children: [
                _buildTile(
                  icon: Icons.dark_mode_rounded,
                  title: 'Dark Mode',
                  trailing: Switch.adaptive(
                    value: isDark,
                    onChanged: (_) => ref.read(themeProvider.notifier).toggle(),
                  ),
                ),
                _buildTile(
                  icon: Icons.notifications_rounded,
                  title: 'Notifications',
                  trailing: Switch.adaptive(
                    value: Hive.box('settings').get('notificationsEnabled', defaultValue: true) as bool,
                    onChanged: (v) {
                      Hive.box('settings').put('notificationsEnabled', v);
                      (context as Element).markNeedsBuild();
                    },
                  ),
                ),
                _AppLockTile(),
                _buildTile(
                  icon: Icons.workspaces_rounded,
                  title: 'Manage Workspaces',
                  subtitle: 'Create and organize your workspaces',
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageWorkspacesScreen()));
                  },
                ),
                _buildTile(
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Manage Accounts',
                  subtitle: 'Add or remove bank accounts and wallets',
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageAccountsScreen()));
                  },
                ),
                _buildTile(
                  icon: Icons.category_rounded,
                  title: 'Manage Categories',
                  subtitle: 'Add or remove custom categories',
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageCategoriesScreen()));
                  },
                ),
                _buildTile(
                  icon: Icons.repeat_rounded,
                  title: 'Recurring Transactions',
                  subtitle: 'Manage salary, subscriptions, and bills',
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const RecurringScreen()));
                  },
                ),
                _buildTile(
                  icon: Icons.handshake_rounded,
                  title: 'Debts & Loans',
                  subtitle: 'Track borrowed and lent money',
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const DebtsScreen()));
                  },
                ),
                _buildTile(
                  icon: Icons.refresh_rounded,
                  title: 'Recalculate Balances',
                  subtitle: 'Fix balances from transaction history',
                  onTap: () async {
                    await ref.read(accountsProvider.notifier).recalculateBalances();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Balances recalculated from transactions'), backgroundColor: Colors.green),
                      );
                    }
                  },
                ),
                _buildTile(
                  icon: Icons.currency_rupee_rounded,
                  title: 'Currency Symbol',
                  subtitle: 'Change your main currency',
                  trailing: DropdownButton<String>(
                    value: currency,
                    underline: const SizedBox(),
                    onChanged: (v) {
                      if (v != null) ref.read(currencyProvider.notifier).setCurrency(v);
                    },
                    items: [
                      const DropdownMenuItem<String>(value: '₹', child: Text('₹')),
                      const DropdownMenuItem<String>(value: r'$', child: Text(r'$')),
                      const DropdownMenuItem<String>(value: '€', child: Text('€')),
                      const DropdownMenuItem<String>(value: '£', child: Text('£')),
                      const DropdownMenuItem<String>(value: '¥', child: Text('¥')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'Data',
              children: [
                _BackupTile(user: user),
                _RestoreTile(user: user),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'Danger Zone',
              children: [
                _DeleteAccountTile(user: user),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'App Info',
              children: [
                _buildTile(icon: Icons.info_outline_rounded, title: 'Version', trailing: const Text('1.0.14')),
                _buildTile(
                  icon: Icons.groups_rounded,
                  title: 'About the Team',
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        title: Row(
                          children: [
                             const Icon(Icons.auto_awesome_rounded, color: Colors.blueAccent),
                             const SizedBox(width: 12),
                             Text('Vybix Dev Studio', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Expense Manager was proudly designed and developed by the creative team at Vybix Dev Studio.',
                              style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700], fontSize: 13),
                            ),
                            const SizedBox(height: 20),
                            _contactItem(Icons.email_outlined, 'vybixcreations@gmail.com', isDark),
                            const SizedBox(height: 12),
                            _contactItem(Icons.phone_iphone_rounded, '8943143060', isDark),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Great!', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                _LogoutTile(user: user),
              ],
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 0, 10),
          child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey)),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2135) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
          ),
          child: Column(
             children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    bool destructive = false,
    VoidCallback? onTap,
  }) {
    return ListTile(
       onTap: onTap,
       contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
       leading: Container(
         padding: const EdgeInsets.all(8),
         decoration: BoxDecoration(color: (destructive ? Colors.red : Colors.grey).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
         child: Icon(icon, color: destructive ? Colors.red : Colors.grey[700], size: 20),
       ),
       title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: destructive ? Colors.red : null, fontSize: 15)),
       subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
       trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }

  Widget _contactItem(IconData icon, String label, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blueAccent),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13, fontWeight: FontWeight.w500))),
      ],
    );
  }
}

class _AppLockTile extends StatefulWidget {
  @override
  State<_AppLockTile> createState() => _AppLockTileState();
}

class _AppLockTileState extends State<_AppLockTile> {
  final _localAuth = LocalAuthentication();

  bool get _isEnabled => Hive.box('settings').get('appLockEnabled', defaultValue: false) as bool;

  Future<void> _toggleAppLock(bool enable) async {
    if (enable) {
      // Check if device has any lock set up
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!isDeviceSupported) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E2135) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.phonelink_lock_rounded, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(child: Text('No Screen Lock')),
                ],
              ),
              content: const Text(
                'Your phone does not have a screen lock set up. Please go to your phone Settings and set up a PIN, pattern, password, or fingerprint first.',
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }

      // Verify identity before enabling
      try {
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Verify your identity to enable App Lock',
          biometricOnly: false,
        );

        if (authenticated) {
          await Hive.box('settings').put('appLockEnabled', true);
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('App Lock enabled'), backgroundColor: Colors.green),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Authentication failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    } else {
      // Verify identity before disabling
      try {
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Verify your identity to disable App Lock',
          biometricOnly: false,
        );

        if (authenticated) {
          await Hive.box('settings').put('appLockEnabled', false);
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('App Lock disabled'), backgroundColor: Colors.orange),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Authentication failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(Icons.fingerprint_rounded, color: Colors.grey[700], size: 20),
      ),
      title: const Text('App Lock', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: const Text('Require fingerprint, PIN or password', style: TextStyle(fontSize: 12)),
      trailing: Switch.adaptive(
        value: _isEnabled,
        onChanged: _toggleAppLock,
      ),
    );
  }
}

class _BackupTile extends StatefulWidget {
  final UserModel? user;
  const _BackupTile({required this.user});

  @override
  State<_BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends State<_BackupTile> {
  bool _isBackingUp = false;

  static const _frequencies = {
    1: 'Every day',
    2: 'Every 2 days',
    7: 'Every week',
    0: 'Manual only',
  };

  int get _currentFrequency => Hive.box('settings').get('backupFrequencyDays', defaultValue: 1) as int;

  String? get _lastBackup {
    final raw = Hive.box('settings').get('lastBackupAt') as String?;
    if (raw == null) return null;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return null;
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Future<void> _doBackup() async {
    if (_isBackingUp || widget.user == null) return;

    setState(() => _isBackingUp = true);

    final result = await BackupService.performBackup(
      widget.user!.email,
      widget.user!.name,
    );

    if (mounted) {
      setState(() => _isBackingUp = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        ListTile(
          onTap: _isBackingUp ? null : _doBackup,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: _isBackingUp
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_upload_rounded, color: Colors.blue, size: 20),
          ),
          title: const Text('Backup Now', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          subtitle: Text(_lastBackup != null ? 'Last backup: $_lastBackup' : 'Never backed up', style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.indigo.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.schedule_rounded, color: Colors.indigo, size: 20),
          ),
          title: const Text('Auto Backup', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          subtitle: Text(_frequencies[_currentFrequency] ?? 'Every day', style: const TextStyle(fontSize: 12)),
          trailing: DropdownButton<int>(
            value: _currentFrequency,
            underline: const SizedBox(),
            style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
            dropdownColor: isDark ? const Color(0xFF1E2135) : Colors.white,
            onChanged: (v) {
              if (v != null) {
                Hive.box('settings').put('backupFrequencyDays', v);
                setState(() {});
              }
            },
            items: _frequencies.entries.map((e) => DropdownMenuItem<int>(
              value: e.key,
              child: Text(e.value),
            )).toList(),
          ),
        ),
      ],
    );
  }
}

class _LogoutTile extends ConsumerStatefulWidget {
  final UserModel? user;
  const _LogoutTile({required this.user});

  @override
  ConsumerState<_LogoutTile> createState() => _LogoutTileState();
}

class _LogoutTileState extends ConsumerState<_LogoutTile> {
  bool _isLoggingOut = false;

  Future<void> _logout() async {
    if (_isLoggingOut || widget.user == null) return;
    setState(() => _isLoggingOut = true);

    // Auto-backup before logout
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backing up your data before logout...')),
      );
    }

    await BackupService.performBackup(
      widget.user!.email,
      widget.user!.name,
    );

    // Close current user's Hive boxes before logout
    final prefix = getCurrentPrefix();
    if (prefix.isNotEmpty) {
      final activeId = Hive.box('settings').get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      await closeWorkspaceBoxes(prefix, activeId);
      // Close workspaces box
      final wsBoxName = 'ws_$prefix';
      if (Hive.isBoxOpen(wsBoxName)) {
        await Hive.box<WorkspaceModel>(wsBoxName).close();
      }
    }

    // Clear ALL persisted login and user data
    final settings = Hive.box('settings');
    await settings.put('isLoggedIn', false);
    await settings.delete('userName');
    await settings.delete('userEmail');
    await settings.delete('userPhotoUrl');
    await settings.delete('currentUserEmail');

    await ref.read(googleSignInProvider).signOut();
    ref.read(authProvider.notifier).state = false;
    ref.read(userProvider.notifier).state = null;

    if (mounted) setState(() => _isLoggingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: _isLoggingOut ? null : _logout,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: _isLoggingOut
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red))
            : const Icon(Icons.power_settings_new_rounded, color: Colors.red, size: 20),
      ),
      title: Text(
        _isLoggingOut ? 'Backing up & logging out...' : 'Logout',
        style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.red, fontSize: 15),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}

class _DeleteAccountTile extends ConsumerStatefulWidget {
  final UserModel? user;
  const _DeleteAccountTile({required this.user});

  @override
  ConsumerState<_DeleteAccountTile> createState() => _DeleteAccountTileState();
}

class _DeleteAccountTileState extends ConsumerState<_DeleteAccountTile> {
  bool _isDeleting = false;

  Future<void> _deleteAccount() async {
    if (_isDeleting || widget.user == null) return;

    // First confirmation
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Expanded(child: Text('Delete Account')),
          ],
        ),
        content: const Text(
          'This will permanently delete ALL your data from our servers including:\n\n'
          '- All workspaces\n'
          '- All transactions, categories, accounts\n'
          '- All budgets, debts, recurring entries\n'
          '- All backup history\n\n'
          'Your local data will also be wiped. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (firstConfirm != true || !mounted) return;

    // Second confirmation with email typing
    final emailController = TextEditingController();
    final finalConfirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final matches = emailController.text.trim().toLowerCase() == widget.user!.email.toLowerCase();
          return AlertDialog(
            backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E2135) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Final Confirmation', style: TextStyle(color: Colors.red)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Type your email to confirm:'),
                const SizedBox(height: 8),
                Text(widget.user!.email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Enter your email',
                    filled: true,
                    fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: matches ? () => Navigator.pop(ctx, true) : null,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Delete Everything'),
              ),
            ],
          );
        },
      ),
    );

    if (finalConfirm != true || !mounted) return;

    setState(() => _isDeleting = true);

    // Step 1: Delete from server
    final result = await BackupService.deleteServerAccount(widget.user!.email);

    if (!result.success) {
      if (mounted) {
        setState(() => _isDeleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server deletion failed: ${result.message}'), backgroundColor: Colors.red),
        );
      }
      return;
    }

    // Step 2: Clear all local Hive data for this user
    final prefix = getCurrentPrefix();
    if (prefix.isNotEmpty) {
      final settings = Hive.box('settings');
      final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      await closeWorkspaceBoxes(prefix, activeId);

      final wsBoxName = 'ws_$prefix';
      if (Hive.isBoxOpen(wsBoxName)) {
        await Hive.box<WorkspaceModel>(wsBoxName).close();
      }
    }

    // Step 3: Clear login state
    final settings = Hive.box('settings');
    await settings.put('isLoggedIn', false);
    await settings.delete('userName');
    await settings.delete('userEmail');
    await settings.delete('userPhotoUrl');
    await settings.delete('currentUserEmail');
    await settings.delete('lastBackupAt');
    await settings.delete('lastRestoreAt');
    await settings.delete('onboardingComplete');

    // Step 4: Sign out of Google
    await ref.read(googleSignInProvider).signOut();
    ref.read(authProvider.notifier).state = false;
    ref.read(userProvider.notifier).state = null;

    if (mounted) {
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted successfully. All data has been wiped.'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: _isDeleting ? null : _deleteAccount,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: _isDeleting
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red))
            : const Icon(Icons.delete_forever_rounded, color: Colors.red, size: 20),
      ),
      title: Text(
        _isDeleting ? 'Deleting account...' : 'Delete Account',
        style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.red, fontSize: 15),
      ),
      subtitle: const Text('Permanently delete all data from our servers', style: TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}

class _RestoreTile extends ConsumerStatefulWidget {
  final UserModel? user;
  const _RestoreTile({required this.user});

  @override
  ConsumerState<_RestoreTile> createState() => _RestoreTileState();
}

class _RestoreTileState extends ConsumerState<_RestoreTile> {
  bool _isRestoring = false;

  Future<void> _doRestore() async {
    if (_isRestoring || widget.user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Restore from Cloud'),
        content: const Text('This will replace all local data with your cloud backup. This cannot be undone.\n\nAre you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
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

    if (confirmed != true) return;

    setState(() => _isRestoring = true);

    final result = await BackupService.performRestore(widget.user!.email);

    if (mounted) {
      if (result.success) {
        ref.invalidate(workspaceListProvider);
        ref.invalidate(activeWorkspaceProvider);
        ref.invalidate(categoriesProvider);
        ref.invalidate(accountsProvider);
        ref.invalidate(transactionsProvider);
        ref.invalidate(budgetsProvider);
        ref.invalidate(debtsProvider);
      }
      setState(() => _isRestoring = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: _isRestoring ? null : _doRestore,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: _isRestoring
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green))
            : const Icon(Icons.cloud_download_rounded, color: Colors.green, size: 20),
      ),
      title: const Text('Restore from Cloud', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: const Text('Replace local data with cloud backup', style: TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}

