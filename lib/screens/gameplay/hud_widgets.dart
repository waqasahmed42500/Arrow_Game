import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Shrinks a little while pressed, then calls [onTap].
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool value) {
    if (widget.onTap != null) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? .92 : 1,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      );
}

BoxDecoration _glossy(Color base, {bool circle = false, double radius = 18}) {
  final dark = Color.lerp(base, Colors.black, .4)!;
  final light = Color.lerp(base, Colors.white, .35)!;
  return BoxDecoration(
    shape: circle ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: circle ? null : BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [light, base],
    ),
    border: Border.all(color: Colors.white, width: 2),
    boxShadow: [BoxShadow(color: dark, offset: const Offset(0, 4))],
  );
}

/// Pause button, level title with progress, and the hearts.
class HudBar extends StatelessWidget {
  const HudBar({
    super.key,
    required this.title,
    required this.busesLeft,
    required this.progress,
    required this.hearts,
    required this.maxHearts,
    required this.onPause,
  });

  final String title;
  final int busesLeft;
  final double progress;
  final int hearts;
  final int maxHearts;
  final VoidCallback onPause;

  static const _ink = Colors.white;

  static final _card = BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF55449C), Color(0xFF33256B)],
    ),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: const Color(0xFFB9AEF0), width: 2),
    boxShadow: const [
      BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PressScale(
          onTap: onPause,
          child: Container(
            width: 50,
            height: 50,
            decoration: _glossy(AppColors.blue, circle: true),
            child: const Icon(Icons.pause_rounded, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: _card,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(title,
                            style: const TextStyle(
                                color: _ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.directions_bus_rounded,
                        color: AppColors.orange, size: 17),
                    const SizedBox(width: 3),
                    Text('$busesLeft left',
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 6),
                // The bar fills smoothly instead of jumping.
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  builder: (_, value, __) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 9,
                      color: AppColors.green,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: _card,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < maxHearts; i++)
                // A lost heart shrinks and turns grey.
                AnimatedScale(
                  scale: i < hearts ? 1 : .75,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.elasticOut,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Image.asset(
                      i < hearts
                          ? 'assets/images/hud_heart.png'
                          : 'assets/images/hud_heart_empty.png',
                      width: 25,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A round power-up button with a count badge and a label.
class PowerButton extends StatelessWidget {
  const PowerButton({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
    required this.color,
    this.active = false,
    this.adWhenEmpty = false,
  });

  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;
  final Color color;

  /// Highlights the button while its mode is switched on.
  final bool active;

  /// With no uses left, the button offers a rewarded ad instead.
  final bool adWhenEmpty;

  @override
  Widget build(BuildContext context) {
    final enabled = count > 0 || adWhenEmpty;
    final showAd = count == 0 && adWhenEmpty;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: PressScale(
        onTap: enabled ? onTap : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // The picture button, with a glow while its mode is on.
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (active)
                        const BoxShadow(
                            color: Colors.white,
                            blurRadius: 16,
                            spreadRadius: 3),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/hud_${label.toLowerCase()}.png',
                    errorBuilder: (_, __, ___) => DecoratedBox(
                      decoration: _glossy(color, circle: true),
                      child: Icon(icon, color: Colors.white, size: 30),
                    ),
                  ),
                ),
                Positioned(
                  right: showAd ? -14 : -4,
                  top: -4,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: showAd ? AppColors.green : AppColors.red,
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: showAd
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.videocam_rounded,
                                  size: 14, color: Colors.white),
                              SizedBox(width: 2),
                              Text('Ad',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900)),
                            ],
                          )
                        : Text('$count',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(blurRadius: 4)])),
          ],
        ),
      ),
    );
  }
}

/// The row of power-ups at the bottom of the screen.
class PowerBar extends StatelessWidget {
  const PowerBar({super.key, required this.buttons});

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .28),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: buttons,
        ),
      );
}

/// A small glossy button with an icon and a label.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.large = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  /// A roomier button for dialogs.
  final bool large;

  @override
  Widget build(BuildContext context) => PressScale(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: large ? 22 : 14, vertical: large ? 13 : 9),
          decoration: _glossy(color, radius: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: large ? 22 : 18),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: large ? 16 : 14,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

/// One line of teaching or tips under the board. Empty text shows nothing.
class HintLine extends StatelessWidget {
  const HintLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        child: text.isEmpty
            ? const SizedBox(width: double.infinity)
            : Container(
                margin: const EdgeInsets.only(top: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tips_and_updates,
                        size: 16, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13)),
                    ),
                  ],
                ),
              ),
      );
}