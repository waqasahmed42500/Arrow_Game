import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../widgets/picture_background.dart';

/// Usage: home: SplashScreen(next: const HomeScreen(), load: yourInitFunction)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next, this.load});

  final Widget next;
  final Future<void> Function()? load;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800));
  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(seconds: 8))
    ..repeat();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    Future<void> load() async {
      try {
        await widget.load?.call();
      } catch (e, s) {
        debugPrint('Splash load failed: $e\n$s');
      }
    }

    await Future.wait([_intro.forward().orCancel.catchError((_) {}), load()]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => widget.next,
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 1.08, end: 1.0)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ));
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.easeOut]) =>
      Interval(from, to, curve: curve).transform(_intro.value);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (context, _) => PictureBackground(
          image: 'bg_home',
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF121A4D), Color(0xFF3A4DB0), Color(0xFF7B4FC9)],
            ),
          ),
          child: CustomPaint(
            painter: _SkyPainter(_loop.value),
            child: SafeArea(
              child: SizedBox.expand(
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    _logo(),
                    const SizedBox(height: 36),
                    _title(),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: _part(0.55, 0.75),
                      child: const Text('THINK  •  AIM  •  CLEAR',
                          style: TextStyle(
                              color: Color(0xFFFFE08A),
                              letterSpacing: 3,
                              fontWeight: FontWeight.w700)),
                    ),
                    const Spacer(flex: 3),
                    _progress(),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    final wave = math.sin(_loop.value * math.pi * 8);
    return Transform.translate(
      offset: Offset(0, wave * 6),
      child: Transform.scale(
        scale: _part(0, 0.45, Curves.elasticOut),
        child: SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: _loop.value * math.pi * 2,
                child: CustomPaint(
                    size: const Size.square(210), painter: _OrbitPainter()),
              ),
              GameLogo(size: 160, fallback: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFE57A), Color(0xFFF2A516)],
                  ),
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFC83D).withAlpha(140),
                      blurRadius: 40 + wave * 12,
                    ),
                  ],
                ),
                child: Transform.translate(
                  offset: Offset(0, -wave * 7),
                  child: const Icon(Icons.arrow_upward_rounded,
                      size: 92, color: Color(0xFF273470)),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title() {
    const text = 'ARROW REALMS';
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(text.length, (i) {
          final start = 0.2 + i * 0.025;
          final t = _part(start, start + 0.25, Curves.easeOutBack);
          return Transform.translate(
            offset: Offset(0, (1 - t) * 30),
            child: Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Text(text[i],
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      shadows: [
                        Shadow(color: Color(0xFF0B1038), offset: Offset(0, 4))
                      ])),
            ),
          );
        }),
      ),
    );
  }

  Widget _progress() {
    // Stops at 90% until loading is really finished.
    final value = Curves.easeInOut.transform(_intro.value) * 0.9;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 10,
              backgroundColor: Colors.white24,
              color: const Color(0xFFFFCA28),
            ),
          ),
          const SizedBox(height: 14),
          const Text('PREPARING YOUR REALM',
              style: TextStyle(
                  color: Colors.white70, fontSize: 12, letterSpacing: 3)),
        ],
      ),
    );
  }
}

/// Faint arrows floating upwards in the background.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    for (var i = 0; i < 22; i++) {
      final s = 6 + random.nextDouble() * 14;
      final x = random.nextDouble() * size.width;
      final speed = 1 + random.nextInt(2);
      final y = (random.nextDouble() - t * speed) % 1.0 * (size.height + 60) - 30;
      final arrow = Path()
        ..moveTo(x, y - s)
        ..lineTo(x + s, y)
        ..lineTo(x + s * 0.35, y)
        ..lineTo(x + s * 0.35, y + s)
        ..lineTo(x - s * 0.35, y + s)
        ..lineTo(x - s * 0.35, y)
        ..lineTo(x - s, y)
        ..close();
      canvas.drawPath(arrow, Paint()..color = Colors.white.withAlpha(16 + i * 2));
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t;
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(8);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white54;
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi * 2 / 3;
      canvas.drawArc(rect, a, 1.2, false, line);
      canvas.drawCircle(
          rect.center + Offset.fromDirection(a + 1.55, rect.width / 2),
          5,
          Paint()..color = const Color(0xFFFFCA28));
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => false;
}
