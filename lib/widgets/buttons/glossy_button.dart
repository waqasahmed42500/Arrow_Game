import 'package:flutter/material.dart';

import '../../services/audio/audio_service.dart';

class GlossyButton extends StatefulWidget {
  const GlossyButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  State<GlossyButton> createState() => _GlossyButtonState();
}

class _GlossyButtonState extends State<GlossyButton> {
  bool _down = false;

  void _press(bool value) => setState(() => _down = value);

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(widget.color, Colors.black, 0.35)!;
    final light = Color.lerp(widget.color, Colors.white, 0.3)!;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: () {
          AudioService.instance.play(Sfx.tap);
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _down ? 0.95 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [light, widget.color],
              ),
              boxShadow: [BoxShadow(color: dark, offset: const Offset(0, 5))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, color: Colors.white),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(widget.label,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
