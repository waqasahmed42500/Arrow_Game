import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../widgets/popups/game_popup.dart';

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
  final Color accent;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final bool compact;

  @override
  State<PremiumCard> createState() => _PremiumCardState();
}

class _PremiumCardState extends State<PremiumCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  Widget _buttons() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: widget.actions,
      );

  Widget _sign(double size) => AnimatedBuilder(
        animation: _loop,
        builder: (_, child) => Transform.rotate(
          angle: sin(_loop.value * pi * 4) * .12 * (1 - _loop.value),
          child: child,
        ),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(widget.accent, Colors.white, .35)!,
                widget.accent,
              ],
            ),
            border: Border.all(
              color: Colors.white,
              width: 3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            widget.icon,
            color: Colors.white,
            size: size * .6,
          ),
        ),
      );

  Widget _slim() => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => Transform.translate(
          offset: Offset(0, 60 * (1 - t)),
          child: child,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF8A5A12),
                        offset: Offset(0, 5),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 5,
                        sigmaY: 5,
                      ),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(
                          10,
                          10,
                          12,
                          10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD9FFF4DC),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFF2B33D),
                            width: 3,
                          ),
                        ),
                        child: Row(
                          children: [
                            _sign(48),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.title,
                                    style: TextStyle(
                                      color: widget.accent,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    widget.message,
                                    style: const TextStyle(
                                      color: Color(0xFF5B4526),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.actions.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              ScaleTransition(
                                scale: _loop.drive(
                                  TweenSequence([
                                    TweenSequenceItem(
                                      tween: Tween(
                                        begin: 1.0,
                                        end: 1.07,
                                      ),
                                      weight: 1,
                                    ),
                                    TweenSequenceItem(
                                      tween: Tween(
                                        begin: 1.07,
                                        end: 1.0,
                                      ),
                                      weight: 1,
                                    ),
                                  ]),
                                ),
                                child: _buttons(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.onClose != null)
                  Positioned(
                    top: -12,
                    right: -4,
                    child: Semantics(
                      button: true,
                      label: 'Close',
                      child: GestureDetector(
                        onTap: widget.onClose,
                        child: const CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black54,
                          child: Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _slim();

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: GamePopup(
        title: widget.title,
        accent: widget.accent,
        onClose: widget.onClose,
        emblemHeight: 92,
        emblem: _sign(92),
        children: [
          PopupText(widget.message),
          if (widget.actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buttons(),
          ],
        ],
      ),
    );
  }
}
