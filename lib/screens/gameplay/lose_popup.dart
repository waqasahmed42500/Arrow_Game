import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// A sad passenger with a broken heart, for the top of the failed popup.
class SadPassenger extends StatelessWidget {
  const SadPassenger({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 150,
        height: 140,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // He droops a little as the popup opens.
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.bounceOut,
              builder: (_, t, child) => Transform.rotate(
                angle: -.1 * t,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
              child: Image.asset(
                'assets/images/passenger_blue_idle.png',
                height: 140,
                cacheHeight: 420,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.sentiment_dissatisfied_rounded,
                    size: 110,
                    color: Colors.white),
              ),
            ),
            const Positioned(right: 0, top: 6, child: _BrokenHeart()),
          ],
        ),
      );
}

class _BrokenHeart extends StatefulWidget {
  const _BrokenHeart();

  @override
  State<_BrokenHeart> createState() => _BrokenHeartState();
}

class _BrokenHeartState extends State<_BrokenHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _beat,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, sin(_beat.value * pi * 2) * 5),
          child: child,
        ),
        child: const Icon(Icons.heart_broken_rounded,
            size: 46,
            color: AppColors.red,
            shadows: [Shadow(color: Colors.white, blurRadius: 10)]),
      );
}

/// "So close!" with how much of the level was already done.
class SoClose extends StatelessWidget {
  const SoClose({super.key, required this.left});

  /// Buses still on the board.
  final int left;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const Text('So close!',
              style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 24,
                  fontWeight: FontWeight.w900)),
          Text(
            left == 1
                ? 'Just 1 bus was left.'
                : 'Only $left buses were left.',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600),
          ),
        ],
      );
}