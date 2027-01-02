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
    with SingleTickerProviderStateMixin {
  late final AnimationController _show = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..forward();

  @override
  void dispose() {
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
    return PopupScrim(
      child: GamePopup(
        title: 'LEVEL COMPLETE!',
        accent: AppColors.orange,
        emblemHeight: 130,
        emblem: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [for (var i = 0; i < 3; i++) _star(i)],
        ),
        children: [
          // The passengers jump for joy.
          ScaleTransition(
            scale: CurvedAnimation(
                parent: _show,
                curve: const Interval(.2, .7, curve: Curves.elasticOut)),
            child: Image.asset(
              'assets/images/win_kids.png',
              height: 128,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 8),
          if (widget.bonus > 0)
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: widget.bonus),
              duration: const Duration(milliseconds: 1400),
              builder: (_, coins, __) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.monetization_on_rounded,
                      color: AppColors.gold, size: 34),
                  const SizedBox(width: 8),
                  Text('+$coins',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900)),
                ],
              ),
            )
          else
            const PopupText('Well played!'),
          if (widget.combo > 1) PopupText('Best combo x${widget.combo}'),
          const SizedBox(height: 16),
          GlossyButton(
            label: widget.nextLabel,
            icon: Icons.play_arrow_rounded,
            color: AppColors.green,
            onPressed: widget.onNext,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: widget.onExit,
            icon: const Icon(Icons.home_rounded, color: Colors.white70),
            label:
                const Text('Home', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}