import 'dart:math';
import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late final AnimationController _floatController;
  late final AnimationController _pulseController;
  late final Animation<double> _floatAnimation;
  late final Animation<double> _pulseAnimation;

  static const _pages = [
    _OnboardingPage(
      title: 'Track Every Penny',
      subtitle: 'Log income & expenses instantly.\nSee exactly where your money goes.',
      icon: Icons.account_balance_wallet_rounded,
      gradientColors: [Color(0xFF667EEA), Color(0xFF764BA2)],
      accentColor: Color(0xFF667EEA),
      emojis: ['\u{1F4B0}', '\u{1F4B3}', '\u{1F4C8}', '\u{2728}'],
    ),
    _OnboardingPage(
      title: 'Multiple Accounts',
      subtitle: 'Cash, bank, wallet, credit cards\u2014all in one place with real-time balances.',
      icon: Icons.account_balance_rounded,
      gradientColors: [Color(0xFF11998E), Color(0xFF38EF7D)],
      accentColor: Color(0xFF11998E),
      emojis: ['\u{1F3E6}', '\u{1F4B5}', '\u{1F4B8}', '\u{1F3AF}'],
    ),
    _OnboardingPage(
      title: 'Smart Budgets',
      subtitle: 'Set limits per category.\nGet alerts before you overspend.',
      icon: Icons.pie_chart_rounded,
      gradientColors: [Color(0xFFFC5C7D), Color(0xFF6A82FB)],
      accentColor: Color(0xFFFC5C7D),
      emojis: ['\u{1F4CA}', '\u{1F514}', '\u{1F6A8}', '\u{1F4AF}'],
    ),
    _OnboardingPage(
      title: 'Recurring & Auto',
      subtitle: 'Salary, rent, subscriptions\u2014auto-tracked so you never forget.',
      icon: Icons.autorenew_rounded,
      gradientColors: [Color(0xFFF093FB), Color(0xFFF5576C)],
      accentColor: Color(0xFFF093FB),
      emojis: ['\u{1F504}', '\u{1F4C5}', '\u{23F0}', '\u{2705}'],
    ),
    _OnboardingPage(
      title: 'Debts & Lending',
      subtitle: 'Track money you owe or are owed.\nNever lose track of debts again.',
      icon: Icons.handshake_rounded,
      gradientColors: [Color(0xFF4FACFE), Color(0xFF00F2FE)],
      accentColor: Color(0xFF4FACFE),
      emojis: ['\u{1F91D}', '\u{1F4DD}', '\u{1F4B1}', '\u{2696}'],
    ),
    _OnboardingPage(
      title: 'Reports & Insights',
      subtitle: 'Beautiful charts, PDF exports,\nand spending insights at a glance.',
      icon: Icons.insights_rounded,
      gradientColors: [Color(0xFFFA709A), Color(0xFFFEE140)],
      accentColor: Color(0xFFFA709A),
      emojis: ['\u{1F4C9}', '\u{1F4C4}', '\u{1F4A1}', '\u{1F31F}'],
    ),
    _OnboardingPage(
      title: 'Cloud Backup',
      subtitle: 'Your data is safe. Auto-backup\nto the cloud, restore anytime.',
      icon: Icons.cloud_done_rounded,
      gradientColors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
      accentColor: Color(0xFF43E97B),
      emojis: ['\u{2601}', '\u{1F512}', '\u{1F4BE}', '\u{1F680}'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -12, end: 12).animate(CurvedAnimation(parent: _floatController, curve: Curves.easeInOut));
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final page = _pages[_currentPage];
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D0F1A) : const Color(0xFFF8F9FF),
      body: Stack(
        children: [
          // Animated background blobs
          ..._buildBackgroundBlobs(page, isDark),

          SafeArea(
            child: Column(
              children: [
                // Skip button
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isLast)
                        TextButton(
                          onPressed: widget.onComplete,
                          child: Text('Skip', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 15, fontWeight: FontWeight.w500)),
                        ),
                    ],
                  ),
                ),

                // PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (context, index) {
                      final p = _pages[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Spacer(flex: 1),
                            // Main illustration
                            _buildIllustration(p, isDark),
                            const SizedBox(height: 48),
                            // Title
                            Text(
                              p.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : Colors.black87,
                                letterSpacing: -0.5,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Subtitle
                            Text(
                              p.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                height: 1.6,
                              ),
                            ),
                            const Spacer(flex: 2),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Page indicator + button
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                  child: Column(
                    children: [
                      // Page dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pages.length, (i) {
                          final isActive = i == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: isActive ? 32 : 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: isActive
                                  ? page.accentColor
                                  : (isDark ? Colors.grey[700] : Colors.grey[300]),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 32),
                      // Action button
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(colors: page.gradientColors),
                            boxShadow: [
                              BoxShadow(
                                color: page.accentColor.withValues(alpha: 0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _nextPage,
                              borderRadius: BorderRadius.circular(20),
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isLast ? 'Get Started' : 'Next',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustration(_OnboardingPage page, bool isDark) {
    return SizedBox(
      height: 260,
      width: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glow ring
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) => Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      page.accentColor.withValues(alpha: isDark ? 0.15 : 0.1),
                      page.accentColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Middle circle
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  page.gradientColors[0].withValues(alpha: isDark ? 0.25 : 0.15),
                  page.gradientColors[1].withValues(alpha: isDark ? 0.15 : 0.08),
                ],
              ),
              border: Border.all(
                color: page.accentColor.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
          ),

          // Inner icon circle
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _floatAnimation.value),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: page.gradientColors,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: page.accentColor.withValues(alpha: 0.4),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Icon(page.icon, size: 50, color: Colors.white),
              ),
            ),
          ),

          // Floating emojis
          ...List.generate(page.emojis.length, (i) {
            final angle = (i * pi / 2) + (pi / 4);
            final radius = 110.0;
            return AnimatedBuilder(
              animation: _floatAnimation,
              builder: (context, child) {
                final extraOffset = sin(_floatController.value * pi + i * 0.8) * 8;
                return Positioned(
                  left: 130 + cos(angle) * radius + extraOffset - 18,
                  top: 130 + sin(angle) * radius - extraOffset - 18,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E2135) : Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: page.accentColor.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(page.emojis[i], style: const TextStyle(fontSize: 16)),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  List<Widget> _buildBackgroundBlobs(_OnboardingPage page, bool isDark) {
    return [
      AnimatedPositioned(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        top: -80,
        right: -60 + (_currentPage * 15.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: page.gradientColors[0].withValues(alpha: isDark ? 0.08 : 0.06),
          ),
        ),
      ),
      AnimatedPositioned(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        bottom: -40,
        left: -40 - (_currentPage * 10.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: page.gradientColors[1].withValues(alpha: isDark ? 0.06 : 0.05),
          ),
        ),
      ),
      AnimatedPositioned(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        top: 200,
        left: -30 + (_currentPage * 20.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: page.accentColor.withValues(alpha: isDark ? 0.05 : 0.04),
          ),
        ),
      ),
    ];
  }
}

class _OnboardingPage {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;
  final List<String> emojis;

  const _OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
    required this.emojis,
  });
}
