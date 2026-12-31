import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

class BoardZoomSlider extends StatelessWidget {
  const BoardZoomSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onReset,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: 52,
          padding: const EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .62),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: .85),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .13),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.zoom_in_rounded,
                size: 19,
                color: Color(0xFF483477),
              ),
              const SizedBox(height: 5),
              RotatedBox(
                quarterTurns: 3,
                child: SizedBox(
                  width: 112,
                  height: 28,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      activeTrackColor: const Color(0xFF6750A4),
                      inactiveTrackColor:
                          const Color(0xFF6750A4).withValues(alpha: .22),
                      thumbColor: const Color(0xFF6750A4),
                      overlayColor:
                          const Color(0xFF6750A4).withValues(alpha: .15),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                    ),
                    child: Slider(
                      min: .75,
                      max: 1.5,
                      divisions: 30,
                      value: value.clamp(.75, 1.5).toDouble(),
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              const Icon(
                Icons.zoom_out_rounded,
                size: 19,
                color: Color(0xFF483477),
              ),
              const SizedBox(height: 7),
              InkWell(
                onTap: onReset,
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.restart_alt_rounded,
                        size: 19,
                        color: Color(0xFF483477),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'RESET',
                        style: TextStyle(
                          color: Color(0xFF483477),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
