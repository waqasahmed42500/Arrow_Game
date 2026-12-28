import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, .72, curve: Curves.elasticOut),
  );

  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, .4, curve: Curves.easeOut),
  );

  late final Animation<Offset> _titleSlide = Tween<Offset>(
    begin: const Offset(0, .35),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _intro,
      curve: const Interval(.28, .8, curve: Curves.easeOutCubic),
    ),
  );

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _ambient,
        builder: (context, _) {
          final wave = _ambient.value * math.pi * 2;
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF101B55),
                  Color(0xFF263E91),
                  Color(0xFF4389D9),
                  Color(0xFF17265F),
                ],
                stops: [0, .38, .72, 1],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -100 + math.sin(wave) * 18,
                  right: -90,
                  child: _glow(const Color(0xFF63D8FF), 270),
                ),
                Positioned(
                  bottom: -120 + math.cos(wave) * 15,
                  left: -100,
                  child: _glow(const Color(0xFF8B5CFF), 300),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SplashParticlesPainter(
                      progress: _ambient.value,
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(flex: 3),
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: Container(
                              width: 176,
                              height: 176,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFE98A),
                                    AppColors.gold,
                                    Color(0xFFE99A16),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .9),
                                  width: 5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withValues(alpha: .3),
                                    blurRadius: 38,
                                    spreadRadius: 8,
                                  ),
                                  const BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 22,
                                    offset: Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: const Stack(
                                alignment: Alignment.center,
                                children: [
                                  Icon(
                                    Icons.arrow_circle_up_rounded,
                                    color: Color(0xFF26356F),
                                    size: 124,
                                  ),
                                  Positioned(
                                    bottom: 22,
                                    child: Icon(
                                      Icons.auto_awesome,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        SlideTransition(
                          position: _titleSlide,
                          child: FadeTransition(
                            opacity: _logoFade,
                            child: Column(
                              children: [
                                Text(
                                  'ARROW REALMS',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(
                                        fontSize: 34,
                                        letterSpacing: 2.2,
                                        fontWeight: FontWeight.w900,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.black38,
                                            blurRadius: 12,
                                            offset: Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  'THINK • AIM • CLEAR',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .78),
                                    fontSize: 12,
                                    letterSpacing: 3.1,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(flex: 2),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 54),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: const LinearProgressIndicator(
                                  minHeight: 5,
                                  backgroundColor: Colors.white24,
                                  color: AppColors.gold,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'PREPARING YOUR REALM',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .72),
                                  fontSize: 10,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 22),
                          child: Text(
                            'A WORLD OF PUZZLES AWAITS',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .5),
                              fontSize: 9,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _glow(Color color, double size) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: .22), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _SplashParticlesPainter extends CustomPainter {
  const _SplashParticlesPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < 34; i++) {
      final seed = i * 37.7;
      final x = ((seed * 1.73) % 100) / 100 * size.width;
      final baseY = ((seed * 2.31) % 100) / 100 * size.height;
      final drift = math.sin(progress * math.pi * 2 + i) * 13;
      final y = (baseY + drift + size.height) % size.height;
      final radius = 1.2 + (i % 4) * .65;
      paint.color = Colors.white.withValues(
        alpha: .12 + (i % 3) * .08,
      );
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}