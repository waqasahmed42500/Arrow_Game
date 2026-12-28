import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Plays once when it appears. It never blocks taps.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_controller),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time) : super(repaint: time);

  final Animation<double> time;
  static const _colors = [
    AppColors.gold,
    AppColors.green,
    AppColors.red,
    AppColors.purple,
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    if (t == 1) return;
    // A fixed seed keeps every piece on the same path between frames.
    final random = Random(7);
    for (var i = 0; i < 90; i++) {
      final x = size.width / 2 + (random.nextDouble() - .5) * size.width * t * 1.6;
      final lift = .3 + random.nextDouble() * .5;
      final y = size.height * (.4 - lift * t * 1.6 + t * t * 1.4);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 12 + i);
      canvas.drawRect(
        const Rect.fromLTWH(-5, -3, 10, 6),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: 1 - t * t),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => false;
}
