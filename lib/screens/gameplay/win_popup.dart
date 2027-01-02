import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/popups/game_popup.dart';

/// The "Level complete" popup: three stars stick out of the top and pop in one
/// by one, then the bonus coins count up.
class WinPopup extends StatefulWidget {
  const WinPopup({
    super.key,
    required this.stars,
    required this.bonus,
    required this.combo,
    required this.nextLabel,
    required this.onNext,
    required this.onExit,
  });

  final int stars;
  final int bonus;
  final int combo;
  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback onExit;

  @override
  State<WinPopup> createState() => _WinPopupState();
}

class _WinPopupState extends State<WinPopup>
    with TickerProviderStateMixin {
  late final AnimationController _show = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..forward();
  late final AnimationController _burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3500))
    ..forward();

  static const _ink = Color(0xFF2B2A66);

  @override
  void dispose() {
    _burst.dispose();
    _show.dispose();
    super.dispose();
  }

  /// The middle star is bigger and sits higher.
  Widget _star(int i) {
    final size = i == 1 ? 112.0 : 84.0;
    final earned = i < widget.stars;
    final start = .15 + i * .2;
    return Padding(
      padding: EdgeInsets.only(bottom: i == 1 ? 18 : 0),
      child: ScaleTransition(
        scale: CurvedAnimation(
            parent: _show,
            curve: Interval(start, start + .4, curve: Curves.elasticOut)),
        child: Transform.rotate(
          angle: (i - 1) * .24,
          child: Image.asset(
            'assets/images/${earned ? 'hud_star' : 'hud_star_empty'}.png',
            width: size,
            height: size,
            errorBuilder: (_, __, ___) => Icon(
                earned ? Icons.star_rounded : Icons.star_border_rounded,
                size: size,
                color: AppColors.gold),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final popup = GamePopup(
        bright: true,
        width: 350,
        title: 'LEVEL COMPLETE!',
        accent: AppColors.orange,
        emblemHeight: 118,
        emblem: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [for (var i = 0; i < 3; i++) _star(i)],
        ),
        children: [
          // The passengers jump for joy, big enough to spill past the card.
          SizedBox(
            height: 162,
            child: OverflowBox(
              maxWidth: 294,
              maxHeight: 194,
              child: ScaleTransition(
                scale: CurvedAnimation(
                    parent: _show,
                    curve: const Interval(.2, .7, curve: Curves.elasticOut)),
                child: Image.asset(
                  'assets/images/win_kids.png',
                  width: 294,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (widget.bonus > 0)
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: widget.bonus),
              duration: const Duration(milliseconds: 1400),
              builder: (_, coins, __) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.monetization_on_rounded,
                      color: Color(0xFFF59E0B), size: 34),
                  const SizedBox(width: 8),
                  Text('+$coins',
                      style: const TextStyle(
                          color: _ink,
                          fontSize: 30,
                          fontWeight: FontWeight.w900)),
                ],
              ),
            )
          else
            const Text('Well played!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: _ink, fontSize: 22, fontWeight: FontWeight.w900)),
          if (widget.combo > 1)
            Text('Best combo x${widget.combo}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          GlossyButton(
            label: widget.nextLabel,
            icon: Icons.play_arrow_rounded,
            color: AppColors.green,
            onPressed: widget.onNext,
          ),
          const SizedBox(height: 2),
          TextButton.icon(
            onPressed: widget.onExit,
            icon: const Icon(Icons.home_rounded, color: _ink),
            label: const Text('Home',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
          ),
        ],
    );

    // Drawn under the card, so the confetti leaps out from behind it.
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Colors.black.withValues(alpha: .45)),
        if (!MediaQuery.disableAnimationsOf(context))
          IgnorePointer(child: CustomPaint(painter: _Confetti(_burst))),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(fit: BoxFit.scaleDown, child: popup),
          ),
        ),
      ],
    );
  }
}

class _Confetti extends CustomPainter {
  _Confetti(this.time) : super(repaint: time);

  final Animation<double> time;

  static const _colours = [
    Color(0xFFFF5252), Color(0xFF40C4FF), Color(0xFF69F0AE), //
    Color(0xFFFFD740), Color(0xFFFF80AB),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (time.isCompleted) return;
    final random = Random(7);
    final t = time.value * 3.5; // seconds
    final fade = ((3.5 - t) / .8).clamp(0.0, 1.0);
    final from = Offset(size.width / 2, size.height * .45);
    // Pieces shoot out fast, slow down in the air and then drift down.
    final spread = 1 - exp(-3 * t);
    for (var i = 0; i < 70; i++) {
      final angle = random.nextDouble() * pi * 2;
      final reach = .35 + random.nextDouble() * .65;
      final at = from +
          Offset(
            cos(angle) * reach * size.width * .68 * spread,
            (sin(angle) * reach - .25) * size.height * .45 * spread +
                size.height * .07 * t * t * (.6 + reach * .6),
          );
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(t * (3 + i % 4) + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 11, height: 6),
            const Radius.circular(2)),
        Paint()..color = _colours[i % _colours.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => false;
}