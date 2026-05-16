import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_management/data/services/recurring_processor.dart';
import 'package:money_management/presentation/screens/home_screen.dart';
import 'package:money_management/presentation/screens/settings_screen.dart';
import 'package:money_management/presentation/screens/add_transaction_screen.dart';
import 'package:money_management/data/models/enums.dart';

// Import newly created screens (we will create them in the next steps)
import 'package:money_management/presentation/screens/reports_screen.dart';
import 'package:money_management/presentation/screens/transactions_history_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late final RecurringProcessor _recurringProcessor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recurringProcessor = ref.read(recurringProcessorProvider);
    // Start processing after the first frame to ensure providers are ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recurringProcessor.start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recurringProcessor.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came back to foreground — restart the timer (it may have been paused)
      // and re-check recurring immediately
      _recurringProcessor.start();
    } else if (state == AppLifecycleState.paused) {
      // App going to background — timer will be unreliable, stop it cleanly
      _recurringProcessor.stop();
    }
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const TransactionsHistoryScreen(),
    const ReportsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        height: 70,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2135).withValues(alpha: 0.98) : Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavButton(
                icon: Icons.grid_view_rounded,
                label: 'Home',
                isSelected: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
                activeColor: primary,
              ),
              _NavButton(
                icon: Icons.receipt_long_rounded,
                label: 'History',
                isSelected: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
                activeColor: primary,
              ),
              _AddButton(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const AddTransactionBottomSheet(initialType: TransactionType.expense),
                  );
                },
              ),
              _NavButton(
                icon: Icons.bar_chart_rounded,
                label: 'Stats',
                isSelected: _currentIndex == 2,
                onTap: () => setState(() => _currentIndex = 2),
                activeColor: primary,
              ),
              _NavButton(
                icon: Icons.settings_suggest_rounded,
                label: 'Menu',
                isSelected: _currentIndex == 3,
                onTap: () => setState(() => _currentIndex = 3),
                activeColor: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color activeColor;

  const _NavButton({required this.icon, required this.label, required this.isSelected, required this.onTap, required this.activeColor});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isSelected ? activeColor : (isDark ? Colors.grey[600] : Colors.grey[400]);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutQuart,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 12 : 8, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            if (isSelected) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        width: 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [primary, primary.withValues(alpha: 0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
      ),
    );
  }
}
