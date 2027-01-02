
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// A compact game popup: the [emblem] sticks out of the top with a turning
/// shine behind it, and the title sits on a ribbon wider than the panel.
class GamePopup extends StatefulWidget {
  const GamePopup({
    super.key,
    required this.title,
    required this.emblem,
    required this.children,
    this.emblemHeight = 96,
    this.accent = AppColors.gold,
    this.onClose,
    this.bright = false,
    this.width = 320,
  });

  final double width;

  /// A cream card for celebrations, in place of the deep blue one.
  final bool bright;

  final String title;
  final Widget emblem;
  final double emblemHeight;

  /// Colour of the shine and the ribbon.
  final Color accent;
  final List<Widget> children;
  final VoidCallback? onClose;

  @override
  State<GamePopup> createState() => _GamePopupState();
}

class _GamePopupState extends State<GamePopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin =
      AnimationController(
        vsync: this,
        duration: const Duration(seconds: 12),
      )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.emblemHeight;

    // The panel starts a little below the middle of the emblem.
    final top = height * .65;

    final popup = SizedBox(
      width: widget.width,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: height / 2 - 120,
            child: IgnorePointer(
              child: RotationTransition(
                turns: _spin,
                child: CustomPaint(
                  size: const Size.square(240),
                  painter: _Rays(widget.accent),
                ),
              ),
            ),
          ),

          Container(
            margin: EdgeInsets.only(
              top: top,
              left: 18,
              right: 18,
            ),
            padding: EdgeInsets.fromLTRB(
              18,
              height - top + 54,
              18,
              18,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: widget.bright
                    ? const [
                        Color(0xFFFFFDF5),
                        Color(0xFFFFE6AE),
                      ]
                    : const [
                        Color(0xFF5B4BC4),
                        Color(0xFF241C62),
                      ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: widget.bright
                    ? const Color(0xFFFFA726)
                    : AppColors.gold,
                width: widget.bright ? 5 : 3,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.children,
            ),
          ),

          Positioned(
            top: 0,
            height: height,
            child: widget.emblem,
          ),

          Positioned(
            top: height - 4,
            left: 4,
            right: 4,
            child: _ribbon(),
          ),

          if (widget.onClose != null)
            Positioned(
              top: top - 14,
              right: 4,
              child: Semantics(
                button: true,
                label: 'Close',
                child: GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .6, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) =>
          Transform.scale(
        scale: scale,
        child: child,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: popup,
      ),
    );
  }

  Widget _ribbon() => Container(
        height: 50,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(
                widget.accent,
                Colors.white,
                .35,
              )!,
              widget.accent,
              Color.lerp(
                widget.accent,
                Colors.black,
                .15,
              )!,
            ],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
          border: Border.all(
            color: Colors.white,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(
                widget.accent,
                Colors.black,
                .5,
              )!,
              offset: const Offset(0, 5),
              blurRadius: 7,
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  offset: Offset(0, 2),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
        ),
      );
}

/// Dims the screen a little and keeps the popup inside it.
class PopupScrim extends StatelessWidget {
  const PopupScrim({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.black.withValues(alpha: .45),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: child,
            ),
          ),
        ),
      );
}

/// White text for the message inside a popup.
class PopupText extends StatelessWidget {
  const PopupText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      );
}

/// A round badge for popups that have no picture of their own.
class PopupBadge extends StatelessWidget {
  const PopupBadge({
    super.key,
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Colors.white, .4)!,
                color,
              ],
            ),
            border: Border.all(
              color: Colors.white,
              width: 4,
            ),
          ),
          child: LayoutBuilder(
            builder: (_, box) => Icon(
              icon,
              color: Colors.white,
              size: box.maxWidth * .55,
            ),
          ),
        ),
      );
}

class _Rays extends CustomPainter {
  const _Rays(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);

    final area = Rect.fromCircle(
      center: centre,
      radius: size.width / 2,
    );

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(
            color,
            Colors.white,
            .5,
          )!.withValues(alpha: .8),
          color.withValues(alpha: 0),
        ],
      ).createShader(area);

    for (var i = 0; i < 12; i++) {
      canvas.drawArc(
        area,
        i * pi / 6,
        pi / 14,
        true,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Rays old) =>
      old.color != color;
}
