import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';
import '../../game/models/arrow.dart';
import '../../game/painter/board_painter.dart';
import '../../services/progress/progress_service.dart';

/// Set to true while testing, to see the tutorial on every tap.
const _alwaysShow = false;

bool _open = false;

/// Explains a power-up the first time it is tapped. Returns true when the
/// power-up should now be used.
Future<bool> showPowerTutorialOnce(BuildContext context, PowerUp power) async {
  if (_open) return false;
  _open = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    final key = 'tutorial_${power.name}';
    if (!_alwaysShow && (prefs.getBool(key) ?? false)) return true;
    if (!context.mounted) return false;
    final use = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => _TutorialCard(power),
      transitionBuilder: (_, animation, __, child) => BackdropFilter(
        filter: ImageFilter.blur(
            sigmaX: 5 * animation.value, sigmaY: 5 * animation.value),
        child: ScaleTransition(
          scale: Tween(begin: .85, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
          child: FadeTransition(opacity: animation, child: child),
        ),
      ),
    );
    if (use == true) await prefs.setBool(key, true);
    return use == true;
  } finally {
    _open = false;
  }
}

({String title, String text, IconData icon, Color colour}) _info(PowerUp p) =>
    switch (p) {
      PowerUp.hint => (
          title: 'Hint',
          text: 'A glowing bus shows your next move. Tap it to send it out.',
          icon: Icons.lightbulb,
          colour: AppColors.orange,
        ),
      PowerUp.undo => (
          title: 'Undo',
          text: 'Made a mistake? Undo brings your last bus back.',
          icon: Icons.undo,
          colour: AppColors.blue,
        ),
      PowerUp.bomb => (
          title: 'Bomb',
          text: 'Tap Bomb, then a blocked bus. It leaves even with no clear '
              'road. Parking rules still apply.',
          icon: Icons.brightness_7,
          colour: AppColors.red,
        ),
      PowerUp.shuffle => (
          title: 'Shuffle',
          text: 'Stuck? Shuffle rearranges the buses on the board.',
          icon: Icons.shuffle,
          colour: AppColors.purple,
        ),
    };

class _TutorialCard extends StatefulWidget {
  const _TutorialCard(this.power);

  final PowerUp power;

  @override
  State<_TutorialCard> createState() => _TutorialCardState();
}

class _TutorialCardState extends State<_TutorialCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200))
    ..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _info(widget.power);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: info.colour,
                        child: Icon(info.icon, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(info.title,
                            style: const TextStyle(
                                color: Color(0xFF26305C),
                                fontSize: 22,
                                fontWeight: FontWeight.w900)),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context, false),
                        icon: const Icon(Icons.close, color: Color(0xFF8A90AE)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 220,
                    child: AspectRatio(
                      aspectRatio: 4 / 5.5,
                      child: CustomPaint(
                        painter: _DemoPainter(
                            widget.power, info.icon, info.colour, _clock),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(info.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFF5F678C),
                          fontSize: 15,
                          height: 1.35)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Try it',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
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

/// A tiny looping game: a hand taps the power-up and the board reacts.
/// The board is 4 x 4 cells with the button underneath.
class _DemoPainter extends CustomPainter {
  _DemoPainter(this.power, this.icon, this.colour, this.clock)
      : super(repaint: clock);

  final PowerUp power;
  final IconData icon;
  final Color colour;
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final s = size.width / 4;
    final t = clock.value;
    double phase(double a, double b) =>
        Curves.easeInOut.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

    for (var i = 0; i < 16; i++) {
      final cell = Rect.fromLTWH((i % 4) * s, (i ~/ 4) * s, s, s).deflate(1);
      canvas.drawRRect(RRect.fromRectAndRadius(cell, const Radius.circular(8)),
          Paint()..color = const Color(0xFFE3E6FA));
    }

    void bus(double col, double row, Direction d, int colourIndex,
        {int length = 1, double scale = 1}) {
      final at = Offset(col * s, row * s);
      canvas.save();
      final pivot = at + Offset(s / 2, s / 2);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(scale);
      canvas.translate(-pivot.dx, -pivot.dy);
      BoardPainter.paintBody(
          canvas,
          Arrow(
              id: 0,
              cell: 0,
              direction: d,
              colorIndex: colourIndex,
              length: length),
          at,
          s);
      canvas.restore();
    }

    final button = Offset(size.width / 2, s * 4.65);
    var hand = Offset(s * 3.4, s * 4.8);
    var press = 0.0;
    void moveHand(Offset to, double from, double until) {
      hand = Offset.lerp(hand, to, phase(from, until))!;
      final tap = (t - until) / .08;
      if (tap > 0 && tap < 1) press = sin(tap * pi);
    }

    switch (power) {
      case PowerUp.hint:
        moveHand(button, .02, .18);
        final target = Offset(s * 1.5, s * 2.5);
        moveHand(target, .4, .56);
        if (t > .26 && t < .66) {
          canvas.drawCircle(
              target,
              s * (.55 + .08 * sin(t * 60)),
              Paint()
                ..color = const Color(0xAAFFC107)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
        }
        bus(1, 2 - 4 * phase(.66, .92), Direction.up, 2);
        bus(3, 1, Direction.right, 0, length: 2);
      case PowerUp.undo:
        // The bus leaves, then Undo drives it back.
        final away = phase(.05, .28) - phase(.6, .85);
        moveHand(button, .32, .52);
        bus(1, 2 - 4 * away, Direction.up, 1);
        bus(3, 1, Direction.right, 0, length: 2);
      case PowerUp.bomb:
        moveHand(button, .02, .18);
        final target = Offset(s * 1.5, s * 2.5);
        moveHand(target, .32, .5);
        bus(2, 1, Direction.right, 0, length: 2); // the road block
        final fly = phase(.6, .9);
        bus(1, 2 - 4.5 * fly, Direction.up, 7, scale: 1 + .5 * sin(fly * pi));
        final boom = (t - .56) / .2;
        if (boom > 0 && boom < 1) {
          for (var i = 0; i < 10; i++) {
            canvas.drawCircle(
                target + Offset.fromDirection(i * pi / 5, s * boom),
                s * .13 * (1 - boom),
                Paint()..color = i.isEven ? AppColors.orange : AppColors.gold);
          }
        }
      case PowerUp.shuffle:
        moveHand(button, .05, .25);
        final m = phase(.35, .7);
        final turned = m > .5;
        final squash = 1 - .35 * sin(m * pi);
        bus(3 * m, 0.0 + 2 * m, turned ? Direction.down : Direction.up, 2,
            scale: squash);
        bus(3 - 2 * m, 1 - m, turned ? Direction.left : Direction.right, 4,
            scale: squash);
        bus(1 + m, 3 - 2 * m, turned ? Direction.right : Direction.left, 1,
            scale: squash);
    }

    // The power-up button.
    final radius = s * .42 * (t < .5 ? 1 - .12 * press : 1);
    canvas.drawCircle(button + const Offset(0, 4), radius,
        Paint()..color = Color.lerp(colour, Colors.black, .4)!);
    canvas.drawCircle(button, radius, Paint()..color = colour);
    _glyph(canvas, icon, button, s * .45, Colors.white);

    // The tapping hand, with a ripple under the fingertip.
    if (press > 0) {
      canvas.drawCircle(
          hand,
          s * .45 * press,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFF26305C));
    }
    final at = hand + Offset(s * .12, s * (.32 - .08 * press));
    _glyph(canvas, Icons.touch_app, at + const Offset(2, 3), s * .75,
        Colors.black38);
    _glyph(canvas, Icons.touch_app, at, s * .75, const Color(0xFF26305C));
  }

  void _glyph(
      Canvas canvas, IconData data, Offset centre, double size, Color color) {
    final text = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(data.codePoint),
        style: TextStyle(
            fontFamily: data.fontFamily,
            package: data.fontPackage,
            fontSize: size,
            color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(_DemoPainter old) => old.power != power;
}
