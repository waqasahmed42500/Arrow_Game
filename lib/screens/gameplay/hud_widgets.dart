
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
          duration: const Duration(milliseconds: 100),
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
    boxShadow: [
      BoxShadow(color: dark, offset: const Offset(0, 4)),
    ],
  );
}

/// Compact premium HUD: pause, level, bus count, progress and hearts.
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

  static const _white = Colors.white;

  static const _panelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF493987),
      Color(0xFF292052),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 360;

    final pauseSize = compact ? 42.0 : 46.0;
    final heartSize = compact ? 19.0 : 21.0;

    return Row(
      children: [
        // Pause control.
        PressScale(
          onTap: onPause,
          child: Container(
            width: pauseSize,
            height: pauseSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF55B9FF),
                  Color(0xFF1767D5),
                ],
              ),
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 7,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.pause_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
        ),

        SizedBox(width: compact ? 6 : 8),

        // Main level and progress panel.
        Expanded(
          child: Container(
            height: 54,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 9 : 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              gradient: _panelGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFBDB0FF),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 9,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _white,
                          fontSize: compact ? 13 : 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .65,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 5 : 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.directions_bus_rounded,
                            color: AppColors.gold,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Text(
                              '$busesLeft left',
                              key: ValueKey(busesLeft),
                              style: const TextStyle(
                                color: _white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Smooth level progress.
                TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: progress.clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Container(
                            height: 6,
                            width: double.infinity,
                            color: Colors.white.withValues(alpha: .16),
                          ),
                          FractionallySizedBox(
                            widthFactor: value,
                            child: Container(
                              height: 6,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF8AF56A),
                                    Color(0xFF35C95A),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        SizedBox(width: compact ? 6 : 8),

        // Health / hearts panel.
        Container(
          height: pauseSize,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF38234F).withValues(alpha: .94),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFFFA0B0).withValues(alpha: .8),
              width: 1.3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x44000000),
                blurRadius: 7,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < maxHearts; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: AnimatedScale(
                    scale: i < hearts ? 1 : .78,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutBack,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Image.asset(
                        i < hearts
                            ? 'assets/images/hud_heart.png'
                            : 'assets/images/hud_heart_empty.png',
                        key: ValueKey(i < hearts),
                        width: heartSize,
                        height: heartSize,
                        fit: BoxFit.contain,
                      ),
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
  final bool active;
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
                          spreadRadius: 3,
                        ),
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
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 22,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: showAd ? AppColors.green : AppColors.red,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: showAd
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.videocam_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 2),
                              Text(
                                'Ad',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            '$count',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                shadows: [Shadow(blurRadius: 4)],
              ),
            ),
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
  final bool large;

  @override
  Widget build(BuildContext context) => PressScale(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: large ? 22 : 14,
            vertical: large ? 13 : 9,
          ),
          decoration: _glossy(color, radius: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: large ? 22 : 18,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: large ? 16 : 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
}

/// One line of teaching or tips under the board.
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.tips_and_updates,
                      size: 16,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      );
}
