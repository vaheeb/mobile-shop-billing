import 'dart:math';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _pulseController;
  late AnimationController _particleController;

  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<double> _logoOpacity;
  late Animation<double> _textSlide;
  late Animation<double> _textOpacity;
  late Animation<double> _subtitleOpacity;
  late Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();

    // Logo animation — scale + rotate in
    _logoController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _logoScale = CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.7, curve: Curves.elasticOut));
    _logoRotation = Tween<double>(begin: -0.5, end: 0.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack)),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.3, curve: Curves.easeIn)),
    );

    // Text animation — slide up + fade in
    _textController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _textSlide = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: const Interval(0.0, 0.6, curve: Curves.easeIn)),
    );
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: const Interval(0.4, 1.0, curve: Curves.easeIn)),
    );

    // Pulse glow behind logo
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _pulseScale = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Particle animation
    _particleController = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat();

    _startSequence();
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 2000));
    if (mounted) widget.onComplete();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accentColor = Color(0xFF3D5AFE);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: Stack(
        children: [
          // Animated background particles
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) => CustomPaint(
              size: MediaQuery.of(context).size,
              painter: _ParticlePainter(_particleController.value, accentColor),
            ),
          ),

          // Gradient orbs
          Positioned(
            top: -120,
            right: -80,
            child: AnimatedBuilder(
              animation: _pulseScale,
              builder: (context, _) => Transform.scale(
                scale: _pulseScale.value,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [accentColor.withValues(alpha: 0.15), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -60,
            child: AnimatedBuilder(
              animation: _pulseScale,
              builder: (context, _) => Transform.scale(
                scale: 1.4 - (_pulseScale.value - 1.0),
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [const Color(0xFF6C63FF).withValues(alpha: 0.12), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Main content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing glow behind logo
                AnimatedBuilder(
                  animation: _pulseScale,
                  builder: (context, child) => Container(
                    width: 140 * _pulseScale.value,
                    height: 140 * _pulseScale.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.2 * (2.0 - _pulseScale.value)),
                          blurRadius: 60,
                          spreadRadius: 20,
                        ),
                      ],
                    ),
                    child: child,
                  ),
                  child: AnimatedBuilder(
                    animation: _logoController,
                    builder: (context, child) => Opacity(
                      opacity: _logoOpacity.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Transform.rotate(
                          angle: _logoRotation.value,
                          child: child,
                        ),
                      ),
                    ),
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.4),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset('assets/images/icon.png', fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // App name
                AnimatedBuilder(
                  animation: _textController,
                  builder: (context, _) => Opacity(
                    opacity: _textOpacity.value,
                    child: Transform.translate(
                      offset: Offset(0, _textSlide.value),
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Colors.white, Color(0xFFB0B8FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: const Text(
                          'Expense Manager',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Subtitle
                AnimatedBuilder(
                  animation: _textController,
                  builder: (context, _) => Opacity(
                    opacity: _subtitleOpacity.value,
                    child: Text(
                      'Smart money tracking',
                      style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.5), letterSpacing: 2),
                    ),
                  ),
                ),

                const SizedBox(height: 60),

                // Loading dots
                AnimatedBuilder(
                  animation: _particleController,
                  builder: (context, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        final delay = i * 0.2;
                        final value = ((_particleController.value + delay) % 1.0);
                        final scale = 0.5 + 0.5 * sin(value * pi);
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accentColor.withValues(alpha: 0.3 + 0.7 * scale),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),

          // Bottom branding
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _textController,
              builder: (context, _) => Opacity(
                opacity: _subtitleOpacity.value,
                child: Text(
                  'by Vybix Dev Studio',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.3)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color color;
  final List<_Particle> _particles;

  _ParticlePainter(this.progress, this.color)
      : _particles = List.generate(20, (i) => _Particle(i));

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      final x = (p.x * size.width + progress * p.speed * size.width) % size.width;
      final y = (p.y * size.height + progress * p.speed * 0.5 * size.height) % size.height;
      final opacity = 0.1 + 0.2 * sin(progress * pi * 2 + p.phase);

      canvas.drawCircle(
        Offset(x, y),
        p.radius,
        Paint()..color = color.withValues(alpha: opacity.clamp(0.05, 0.3)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => oldDelegate.progress != progress;
}

class _Particle {
  final double x, y, radius, speed, phase;
  _Particle(int seed)
      : x = _seededRandom(seed * 7),
        y = _seededRandom(seed * 13),
        radius = 1.5 + _seededRandom(seed * 19) * 3,
        speed = 0.2 + _seededRandom(seed * 31) * 0.6,
        phase = _seededRandom(seed * 37) * pi * 2;

  static double _seededRandom(int seed) => ((sin(seed.toDouble()) * 43758.5453) % 1).abs();
}
