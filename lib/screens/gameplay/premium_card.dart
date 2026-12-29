import 'package:flutter/material.dart';

/// A card with a glowing badge and a bouncy entrance. The full size is a
/// dark-purple card for big moments such as "no moves left"; the compact size
/// is a slim white bar for short alerts.
class PremiumCard extends StatefulWidget {
  const PremiumCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.accent,
    this.actions = const [],
    this.onClose,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Colour of the badge and the glow around the card.
  final Color accent;
  final List<Widget> actions;

  /// Shows a small close button in the compact size.
  final VoidCallback? onClose;
  final bool compact;

  @override
  State<PremiumCard> createState() => _PremiumCardState();
}

class _PremiumCardState extends State<PremiumCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  BoxDecoration _frame(double radius) => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4B3FB0), Color(0xFF221A66)],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFFFD54F), width: 2),
        boxShadow: [
          BoxShadow(color: widget.accent.withValues(alpha: .45), blurRadius: 24),
          const BoxShadow(
              color: Colors.black54, blurRadius: 16, offset: Offset(0, 8)),
        ],
      );

  Widget _badge(double size) => AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(widget.accent, Colors.white, .35)!, widget.accent],
            ),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: widget.accent.withValues(alpha: .65),
                blurRadius: 8 + 14 * _pulse.value,
              ),
            ],
          ),
          child: child,
        ),
        child: Icon(widget.icon, color: Colors.white, size: size * .55),
      );

  Widget _full() => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 34, left: 28, right: 28),
            padding: const EdgeInsets.fromLTRB(18, 46, 18, 18),
            decoration: _frame(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    shadows: [Shadow(color: Colors.black54, offset: Offset(0, 2))],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                if (widget.actions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: widget.actions,
                  ),
                ],
              ],
            ),
          ),
          _badge(68),
        ],
      );

  Widget _compact() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .96),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: widget.accent, width: 2),
          boxShadow: const [
            BoxShadow(
                color: Colors.black26, blurRadius: 14, offset: Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            _badge(46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: Color(0xFF26305C),
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8,
                    ),
                  ),
                  Text(
                    widget.message,
                    style: const TextStyle(color: Color(0xFF5F678C), fontSize: 12),
                  ),
                ],
              ),
            ),
            if (widget.actions.isNotEmpty) ...[
              const SizedBox(width: 6),
              ...widget.actions,
            ],
            if (widget.onClose != null)
              IconButton(
                onPressed: widget.onClose,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, color: Color(0xFF8A90AE), size: 20),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * -24),
          child: Transform.scale(scale: .9 + .1 * t, child: child),
        ),
      ),
      child: widget.compact ? _compact() : _full(),
    );
  }
}
