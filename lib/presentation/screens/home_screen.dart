import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/core/theme/app_theme.dart';
import 'package:money_management/data/models/account_model.dart';
import 'package:money_management/data/models/debt_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:money_management/presentation/screens/add_transaction_screen.dart';
import 'package:money_management/presentation/screens/debts_screen.dart';
import 'package:money_management/presentation/screens/manage_accounts_screen.dart';
import 'package:money_management/presentation/screens/manage_workspaces_screen.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:money_management/presentation/screens/notifications_screen.dart';
import 'package:money_management/presentation/screens/recurring_screen.dart';
import 'package:money_management/data/models/recurring_model.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/presentation/widgets/transaction_list_item.dart';
import 'package:uuid/uuid.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(transactionsProvider);
    final accounts = ref.watch(accountsProvider);
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(categoriesProvider);
    final debts = ref.watch(debtsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    double totalBalance = 0;
    double totalIncome = 0;
    double totalExpense = 0;

    for (var acc in accounts) {
      totalBalance += acc.balance;
    }

    final now = DateTime.now();
    for (var t in transactions) {
      if (t.date.month == now.month && t.date.year == now.year) {
        if (t.type == TransactionType.income) totalIncome += t.amount;
        if (t.type == TransactionType.expense) totalExpense += t.amount;
      }
    }

    final totalOwedToMe = debts.where((d) => d.type == DebtType.owedToMe && !d.isPaid).fold(0.0, (sum, d) => sum + d.amount);
    final totalOwedByMe = debts.where((d) => d.type == DebtType.owedByMe && !d.isPaid).fold(0.0, (sum, d) => sum + d.amount);

    final recent = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final recentFive = recent.take(5).toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context, ref, totalBalance, totalIncome, totalExpense, currency, isDark)),
          SliverToBoxAdapter(child: _buildQuickActions(context)),
          SliverToBoxAdapter(child: _buildDebtSummary(context, totalOwedToMe, totalOwedByMe, currency, isDark)),
          SliverToBoxAdapter(child: _buildAccountCards(context, ref, accounts, currency, isDark)),
          SliverToBoxAdapter(child: _buildUpcomingRecurring(context, ref, currency, isDark)),
          SliverToBoxAdapter(child: _buildRecentHeader(context, ref)),
          recentFive.isEmpty
              ? SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long_rounded, size: 60, color: Colors.grey.withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('No recent transactions', style: TextStyle(color: Colors.grey[500])),
                        ],
                      ),
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final transaction = recentFive[index];
                      final category = categories.firstWhere(
                        (c) => c.id == transaction.categoryId,
                        orElse: () => CategoryModel(
                          id: 'unknown',
                          name: 'Unknown',
                          type: transaction.type,
                          iconCode: Icons.help_outline_rounded.codePoint,
                        ),
                      );
                      final acc = accounts.where((a) => a.id == transaction.accountId).firstOrNull;
                      final toAcc = accounts.where((a) => a.id == transaction.toAccountId).firstOrNull;
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: TransactionListItem(
                          transaction: transaction,
                          category: category,
                          accountName: acc?.name,
                          toAccountName: toAcc?.name,
                          currency: currency,
                          onDismiss: () => ref.read(transactionsProvider.notifier).deleteTransaction(transaction),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AddTransactionBottomSheet(
                                initialType: transaction.type,
                                initialTransaction: transaction,
                              ),
                            );
                          },
                        ),
                      );
                    },
                    childCount: recentFive.length,
                  ),
                ),
          const SliverToBoxAdapter(child: SizedBox(height: 160)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, double totalBalance, double totalIncome, double totalExpense, String currency, bool isDark) {
    final workspaceName = ref.watch(activeWorkspaceNameProvider);
    final workspaces = ref.watch(workspaceListProvider);
    final activeId = ref.watch(activeWorkspaceProvider);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
            ? [const Color(0xFF3D5AFE), const Color(0xFF304FFE)]
            : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Workspace pill on left, action icons on right
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Workspace Switcher
              PopupMenuButton<String>(
                onSelected: (id) {
                  if (id == '_manage') {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => const ManageWorkspacesScreen(),
                    ));
                  } else {
                    ref.read(activeWorkspaceProvider.notifier).switchWorkspace(id);
                  }
                },
                offset: const Offset(0, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                color: isDark ? const Color(0xFF1E2135) : Colors.white,
                itemBuilder: (context) => [
                  ...workspaces.map((w) => PopupMenuItem<String>(
                    value: w.id,
                    child: Row(
                      children: [
                        Icon(
                          w.id == activeId ? Icons.check_circle_rounded : Icons.circle_outlined,
                          size: 18,
                          color: w.id == activeId
                              ? const Color(0xFF3D5AFE)
                              : (isDark ? Colors.grey : Colors.grey[400]),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            w.name,
                            style: TextStyle(
                              fontWeight: w.id == activeId ? FontWeight.bold : FontWeight.normal,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        if (w.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3D5AFE).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('Default', style: TextStyle(fontSize: 10, color: Color(0xFF3D5AFE))),
                          ),
                      ],
                    ),
                  )),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: '_manage',
                    child: Row(
                      children: [
                        Icon(Icons.settings_rounded, size: 18, color: isDark ? Colors.grey : Colors.grey[600]),
                        const SizedBox(width: 10),
                        Text('Manage Workspaces', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.workspaces_rounded, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: Text(
                          workspaceName,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),
              // Action icons
              Row(
                children: [
                  // Notification bell with unread badge
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_rounded, color: Colors.white, size: 20),
                          if (ref.watch(unreadNotificationCountProvider) > 0)
                            Positioned(
                              right: -6,
                              top: -6,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                child: Text(
                                  '${ref.watch(unreadNotificationCountProvider)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => ref.read(themeProvider.notifier).toggle(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(isDark ? Icons.light_mode_rounded : Icons.wb_sunny_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // User greeting row — full width, no competition with other elements
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                backgroundImage: ref.watch(userProvider)?.photoUrl != null
                    ? NetworkImage(ref.watch(userProvider)!.photoUrl!)
                    : null,
                child: ref.watch(userProvider)?.photoUrl == null
                    ? const Icon(Icons.person_rounded, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                    ),
                    Text(
                      ref.watch(userProvider)?.name ?? 'User',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            'Total Balance',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 14),
          ),
          const SizedBox(height: 6),
          _AnimatedBalance(balance: totalBalance, currency: currency),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: _SummaryChip(
                  label: 'Income',
                  amount: totalIncome,
                  currency: currency,
                  icon: Icons.arrow_downward_rounded,
                  color: AppTheme.incomeColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _SummaryChip(
                  label: 'Expense',
                  amount: totalExpense,
                  currency: currency,
                  icon: Icons.arrow_upward_rounded,
                  color: AppTheme.expenseColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDebtSummary(BuildContext context, double totalOwedToMe, double totalOwedByMe, String currency, bool isDark) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const DebtsScreen()));
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2135) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.handshake_rounded, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                const Text('Debts & Loans', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey[400]),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _DebtChip(
                    label: 'Owed to Me',
                    amount: totalOwedToMe,
                    currency: currency,
                    color: Colors.green,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DebtChip(
                    label: 'Owed by Me',
                    amount: totalOwedByMe,
                    currency: currency,
                    color: Colors.red,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountCards(BuildContext context, WidgetRef ref, List<AccountModel> accounts, String currency, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Accounts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageAccountsScreen()));
                },
                child: Text('Manage', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 170,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: accounts.length,
            itemBuilder: (context, i) {
              final acc = accounts[i];
              List<Color> colors;
              IconData icon;
              IconData bgIcon;
              
              switch (acc.type) {
                case AccountType.cash:
                  colors = isDark ? [const Color(0xFF00E676), const Color(0xFF00C853)] : [const Color(0xFFE8F5E9), const Color(0xFFC8E6C9)];
                  icon = Icons.payments_rounded;
                  bgIcon = Icons.currency_rupee_rounded;
                  break;
                case AccountType.bank:
                  colors = isDark ? [const Color(0xFF00B0FF), const Color(0xFF0081CB)] : [const Color(0xFFE3F2FD), const Color(0xFFBBDEFB)];
                  icon = Icons.account_balance_rounded;
                  bgIcon = Icons.account_balance_rounded;
                  break;
                case AccountType.wallet:
                  colors = isDark ? [const Color(0xFFD500F9), const Color(0xFFAA00FF)] : [const Color(0xFFF3E5F5), const Color(0xFFE1BEE7)];
                  icon = Icons.wallet_rounded;
                  bgIcon = Icons.wallet_rounded;
                  break;
                case AccountType.creditCard:
                  colors = isDark ? [const Color(0xFFFF6D00), const Color(0xFFFF3D00)] : [const Color(0xFFFFF3E0), const Color(0xFFFFE0B2)];
                  icon = Icons.credit_card_rounded;
                  bgIcon = Icons.stars_rounded;
                  break;
              }

              final isCredit = acc.type == AccountType.creditCard;
              final textColor = isDark ? Colors.white : Colors.blueGrey.shade900;
              final subtextColor = isDark ? Colors.white.withValues(alpha: 0.7) : Colors.blueGrey.shade600;

              return Container(
                width: 220,
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: colors[0].withValues(alpha: 0.25),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -30,
                      bottom: -30,
                      child: Icon(bgIcon, size: 100, color: (isDark ? Colors.white : colors[0]).withValues(alpha: 0.1)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : colors[0]).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(icon, color: textColor, size: 20),
                            ),
                            Text(
                              acc.type.name.toUpperCase(),
                              style: TextStyle(color: subtextColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(acc.name, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        MoneyText(
                          amount: isCredit && acc.limit != null ? (acc.limit! - acc.balance) : acc.balance,
                          currency: currency,
                          style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        if (isCredit && acc.limit != null) ...[
                          const SizedBox(height: 12),
                          _buildCreditUsage(acc, isDark),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Row(
        children: [
          _QuickAction(icon: Icons.add_rounded, label: 'Income', color: Colors.green, onTap: () => _showAdd(context, TransactionType.income)),
          const SizedBox(width: 16),
          _QuickAction(icon: Icons.remove_rounded, label: 'Expense', color: Colors.red, onTap: () => _showAdd(context, TransactionType.expense)),
          const SizedBox(width: 16),
          _QuickAction(icon: Icons.swap_horiz_rounded, label: 'Transfer', color: Colors.blue, onTap: () => _showAdd(context, TransactionType.transfer)),
          const SizedBox(width: 16),
          _QuickAction(icon: Icons.handshake_rounded, label: 'Debts', color: Colors.purple, onTap: () {
             Navigator.push(context, MaterialPageRoute(builder: (context) => const DebtsScreen()));
          }),
          const SizedBox(width: 16),
          _QuickAction(icon: Icons.autorenew_rounded, label: 'Recurring', color: Colors.orange, onTap: () {
             Navigator.push(context, MaterialPageRoute(builder: (context) => const RecurringScreen()));
          }),
        ],
      ),
    );
  }

  Widget _buildUpcomingRecurring(BuildContext context, WidgetRef ref, String currency, bool isDark) {
    final upcoming = ref.watch(upcomingRecurringProvider);
    if (upcoming.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Upcoming', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringScreen())),
                child: Text('See All', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 80,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: upcoming.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final r = upcoming[i];
              final daysUntil = r.nextDueDate.difference(DateTime.now()).inDays;
              final isOverdue = daysUntil < 0;
              final color = r.type == TransactionType.income ? Colors.green : Colors.red;

              return GestureDetector(
                onTap: () => _showRecurringActionDialog(context, ref, r, currency, isDark),
                child: Container(
                  width: 160,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E2135) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isOverdue ? Border.all(color: Colors.red.withValues(alpha: 0.5)) : null,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
                          Icon(Icons.repeat_rounded, size: 14, color: Colors.grey[400]),
                        ],
                      ),
                      MoneyText(amount: r.amount, currency: currency, maxChars: 12, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
                      Text(
                        '${isOverdue ? 'Overdue' : (daysUntil == 0 ? 'Due today' : 'In $daysUntil days')}${r.dueTimeLabel != null ? ' ${r.dueTimeLabel}' : ''}',
                        style: TextStyle(fontSize: 11, color: isOverdue ? Colors.red : Colors.grey[500]),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showRecurringActionDialog(BuildContext context, WidgetRef ref, RecurringTransactionModel r, String currency, bool isDark) {
    final color = r.type == TransactionType.income ? Colors.green : Colors.red;
    final daysUntil = r.nextDueDate.difference(DateTime.now()).inDays;
    final isOverdue = daysUntil < 0;
    final isDueToday = daysUntil == 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2135) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.repeat_rounded, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.black87)),
                      const SizedBox(height: 2),
                      Text(
                        isOverdue ? 'Overdue by ${-daysUntil} day${-daysUntil > 1 ? "s" : ""}' : (isDueToday ? 'Due today' : 'Due in $daysUntil days'),
                        style: TextStyle(fontSize: 13, color: isOverdue ? Colors.red : (isDueToday ? Colors.orange : Colors.grey[500])),
                      ),
                    ],
                  ),
                ),
                MoneyText(amount: r.amount, currency: currency, maxChars: 14, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: color)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8)),
                  child: Text(r.frequencyLabel, style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: (r.mode == RecurrenceMode.auto ? Colors.blue : Colors.purple).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(r.mode == RecurrenceMode.auto ? 'Auto' : 'Smart', style: TextStyle(fontSize: 11, color: r.mode == RecurrenceMode.auto ? Colors.blue : Colors.purple, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final tx = TransactionModel(
                    id: const Uuid().v4(),
                    amount: r.amount,
                    type: r.type,
                    categoryId: r.categoryId,
                    accountId: r.accountId,
                    date: DateTime.now(),
                    note: r.note ?? r.name,
                  );
                  await ref.read(transactionsProvider.notifier).addTransaction(tx);
                  await ref.read(recurringProvider.notifier).advanceNextDueDate(r.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${r.name}: $currency${r.amount.toStringAsFixed(0)} added'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.check_rounded),
                label: const Text('Confirm & Add Transaction', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Skip button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ref.read(recurringProvider.notifier).advanceNextDueDate(r.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${r.name} skipped')),
                    );
                  }
                },
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Skip This Time', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentHeader(BuildContext context, WidgetRef ref) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(24, 32, 24, 16),
      child: Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  void _showAdd(BuildContext context, TransactionType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionBottomSheet(initialType: type),
    );
  }

  Widget _buildCreditUsage(AccountModel acc, bool isDark) {
    final limit = acc.limit ?? 0;
    final used = acc.balance;
    final percent = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
    final color = isDark ? Colors.white : Colors.orange.shade900;
    
    String billStatus = '';
    if (acc.dueDay != null) {
      final now = DateTime.now();
      final dueDay = acc.dueDay!;
      if (now.day <= dueDay) {
        billStatus = 'Due in ${dueDay - now.day} days';
      } else {
        billStatus = 'Due next month';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Text(billStatus, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 10, fontWeight: FontWeight.bold)),
             Text('${(percent * 100).toStringAsFixed(0)}% used', style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percent,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color.withValues(alpha: 0.6)),
            minHeight: 4,
          ),
        ),
      ],
    );
  }
}

class _AnimatedBalance extends StatelessWidget {
  final double balance;
  final String currency;

  const _AnimatedBalance({required this.balance, required this.currency});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: balance),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeOutQuint,
      builder: (context, value, _) {
        return MoneyText(
          amount: value,
          currency: currency,
          maxChars: 16,
          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: -1),
        );
      },
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final IconData icon;
  final Color color;

  const _SummaryChip({required this.label, required this.amount, required this.currency, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
                MoneyText(
                  amount: amount,
                  currency: currency,
                  maxChars: 12,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtChip extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final Color color;
  final bool isDark;

  const _DebtChip({required this.label, required this.amount, required this.currency, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.08 : 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          const SizedBox(height: 4),
          MoneyText(
            amount: amount,
            currency: currency,
            maxChars: 12,
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2135) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600])),
        ],
      ),
    );
  }
}
