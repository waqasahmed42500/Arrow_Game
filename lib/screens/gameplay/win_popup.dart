import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/buttons/glossy_button.dart';

/// The "Level complete" popup: a ribbon, three stars that pop in one by one,
/// the bonus and the buttons.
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
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..forward();

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  Animation<double> _part(double from, double to, Curve curve) =>
      CurvedAnimation(parent: _show, curve: Interval(from, to, curve: curve));

  /// The middle star is bigger and sits higher.
  Widget _star(int i) {
    final size = i == 1 ? 108.0 : 82.0;
    final earned = i < widget.stars;
    final fallback = Icon(earned ? Icons.star_rounded : Icons.star_border_rounded,
        size: size, color: earned ? AppColors.gold : Colors.white38);
    final start = .2 + i * .18;
    return Padding(
      padding: EdgeInsets.only(bottom: i == 1 ? 18 : 0),
      child: ScaleTransition(
        scale: _part(start, start + .4, Curves.elasticOut),
        child: Transform.rotate(
          angle: (i - 1) * .22,
          child: Image.asset(
            'assets/images/${earned ? 'star' : 'star_empty'}.png',
            width: size,
            height: size,
            errorBuilder: (_, __, ___) => fallback,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: .65),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ScaleTransition(
            scale: _part(0, .35, Curves.easeOutBack),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 360),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF5B46B8), Color(0xFF221A5C)],
                ),
                border: Border.all(color: AppColors.gold, width: 3),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.gold.withValues(alpha: .4),
                      blurRadius: 32),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [for (var i = 0; i < 3; i++) Flexible(child: _star(i))],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF2A516), Color(0xFFFFD85A), Color(0xFFF2A516)],
                      ),
                    ),
                    child: const Text(
                      'LEVEL COMPLETE!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Color(0xFF4A2A00),
                          fontSize: 22,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  if (widget.bonus > 0) ...[
                    const SizedBox(height: 14),
                    // The coins count up.
                    TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: widget.bonus),
                      duration: const Duration(milliseconds: 1400),
                      builder: (_, coins, __) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.monetization_on_rounded,
                              color: AppColors.gold, size: 30),
                          const SizedBox(width: 8),
                          Text('+$coins',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ],
                  if (widget.combo > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Best combo x${widget.combo}',
                          style: const TextStyle(color: Colors.white70)),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: GlossyButton(
                      label: widget.nextLabel,
                      icon: Icons.play_arrow,
                      color: AppColors.green,
                      onPressed: widget.onNext,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: widget.onExit,
                    icon: const Icon(Icons.home_rounded, color: Colors.white70),
                    label: const Text('Home',
                        style: TextStyle(color: Colors.white70, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
