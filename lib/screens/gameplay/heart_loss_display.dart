import 'dart:async';
import 'package:flutter/material.dart';

class HeartLossDisplay extends StatefulWidget {
  const HeartLossDisplay({
    super.key,
    required this.hearts,
    required this.maxHearts,
    required this.heartSize,
  });

  final int hearts;
  final int maxHearts;
  final double heartSize;

  @override
  State<HeartLossDisplay> createState() => _HeartLossDisplayState();
}

class _HeartLossDisplayState extends State<HeartLossDisplay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  }

  Timer? _messageTimer;
  int? _lostIndex;
  bool _showMessage = false;

  @override
  void didUpdateWidget(covariant HeartLossDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.hearts < oldWidget.hearts) {
      _lostIndex = widget.hearts;
      _showMessage = true;

      _messageTimer?.cancel();
      _controller.forward(from: 0);

      _messageTimer = Timer(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        setState(() => _showMessage = false);
      });
    }

    if (widget.hearts > oldWidget.hearts) {
      _lostIndex = null;
      _showMessage = false;
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.maxHearts; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: _buildHeart(i),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: _showMessage
              ? Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: const Text(
                    '−1',
                    style: TextStyle(
                      color: Color(0xFFFF6878),
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Colors.red,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildHeart(int index) {
    final alive = index < widget.hearts;
    final isLost = index == _lostIndex;

    if (!isLost) {
      return AnimatedScale(
        scale: alive ? 1 : .78,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        child: Image.asset(
          alive
              ? 'assets/images/hud_heart.png'
              : 'assets/images/hud_heart_empty.png',
          width: widget.heartSize,
          height: widget.heartSize,
          fit: BoxFit.contain,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final shake = t < .5
            ? (t * 20).round().isEven ? -4.0 : 4.0
            : 0.0;

        return Transform.translate(
          offset: Offset(shake, 0),
          child: Transform.scale(
            scale: 1 + (t < .35 ? t * .55 : (1 - t) * .12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  'assets/images/hud_heart.png',
                  width: widget.heartSize,
                  height: widget.heartSize,
                  fit: BoxFit.contain,
                  color: Color.lerp(
                    Colors.white,
                    const Color(0xFFFF263F),
                    (t * 2).clamp(0.0, 1.0),
                  ),
                  colorBlendMode: BlendMode.modulate,
                ),
                if (t > .35)
                  Opacity(
                    opacity: ((t - .35) / .65).clamp(0.0, 1.0),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: widget.heartSize * .8,
                      shadows: const [
                        Shadow(
                          color: Colors.red,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}