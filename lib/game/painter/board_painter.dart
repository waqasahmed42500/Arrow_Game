import 'dart:math';

import 'package:flutter/material.dart';

import '../models/arrow.dart';
import '../models/board_state.dart';

/// A bus that is driving away. Each one has its own clock, so several can
/// leave at the same time.
class ExitingBus {
  ExitingBus(this.arrow, this.controller);
  final Arrow arrow;
  final AnimationController controller;
}

/// Draws the 3D-style parking lot, the buses and their departure.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.board,
    required this.shake,
    required this.exiting,
    this.shakingCell,
    this.hintCell,
  }) : super(
            repaint: Listenable.merge(
                [shake, ...exiting.map((bus) => bus.controller)]));

  final BoardState board;
  final Animation<double> shake;
  final List<ExitingBus> exiting;
  final int? shakingCell;
  final int? hintCell;

  static const _palette = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFDD835),
    Color(0xFF8E24AA),
    Color(0xFFEC407A),
    Color(0xFF00ACC1),
    Color(0xFFFB8C00),
  ];

  static Color colorOf(int index) => _palette[index % _palette.length];

  /// The bus first rolls back a little, then accelerates away.
  static const _back = .14;
  static const _split = .15;

  /// Position along the heading, in cells, at animation time [t].
  static double _position(double t, double distance) {
    if (t < _split) return -_back * sin(t / _split * pi / 2);
    final u = (t - _split) / (1 - _split);
    return -_back + (distance + _back) * u * u;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width / board.columns;
    Offset origin(int cell) => Offset(
        (cell % board.columns) * side, (cell ~/ board.columns) * side);
    final keys = {
      for (final a in board.arrows.values)
        if (a.type == ArrowType.chain) a.needsId,
    };

    // A thick slab built from cells, so it follows the shape of the level.
    bool solid(int r, int c) =>
        r >= 0 &&
        r < board.rows &&
        c >= 0 &&
        c < board.columns &&
        !board.holes.contains(r * board.columns + c);
    final cells = [
      for (var cell = 0; cell < board.rows * board.columns; cell++)
        if (!board.holes.contains(cell)) cell,
    ];
    for (final cell in cells) {
      canvas.drawRect(
          (origin(cell) & Size.square(side))
              .shift(Offset(0, side * .1))
              .inflate(.5),
          Paint()..color = const Color(0xFF4F54A3));
    }
    for (final cell in cells) {
      canvas.drawRect((origin(cell) & Size.square(side)).inflate(.5),
          Paint()..color = const Color(0xFFE3E6FA));
    }
    final edge = Paint()
      ..color = Colors.white
      ..strokeWidth = 3;
    final slot = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22000000);
    for (final cell in cells) {
      final r = cell ~/ board.columns;
      final c = cell % board.columns;
      final rect = origin(cell) & Size.square(side);
      if (!solid(r - 1, c)) canvas.drawLine(rect.topLeft, rect.topRight, edge);
      if (!solid(r, c - 1)) canvas.drawLine(rect.topLeft, rect.bottomLeft, edge);
      if (!solid(r, c + 1)) {
        canvas.drawLine(rect.topRight, rect.bottomRight, edge);
      }
      if (board.walls.contains(cell)) {
        _crate(canvas, rect.deflate(side * .12), side);
      } else {
        if ((r + c).isEven) {
          canvas.drawRect(rect, Paint()..color = const Color(0x0A000000));
        }
        canvas.drawRect(rect, slot);
      }
    }

    final distance = max(board.rows, board.columns) + 4.0;
    for (final bus in exiting) {
      _smoke(canvas, bus, origin(bus.arrow.cell), side, distance);
    }

    for (final a in board.arrows.values) {
      var offset = origin(a.cell);
      if (a.cell == shakingCell && shake.isAnimating) {
        offset += Offset(sin(shake.value * pi * 6) * side * .1, 0);
      }
      _bus(canvas, a, offset, side);
      if (keys.contains(a.id)) {
        _icon(canvas, Icons.vpn_key, offset + Offset(side * .2, side * .2),
            side * .3);
      }
      if (a.cell == hintCell) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              _footprint(a, offset, side).deflate(side * .04),
              Radius.circular(side * .2)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = side * .09
            ..color = Colors.white,
        );
      }
    }

    for (final bus in exiting) {
      final pos = _position(bus.controller.value, distance);
      final d = bus.arrow.direction;
      _bus(
        canvas,
        bus.arrow,
        origin(bus.arrow.cell) + Offset(d.dc * pos, d.dr * pos) * side,
        side,
        roll: pos,
      );
    }
  }

  /// Puffs of dust left along the road behind a departing bus.
  void _smoke(
      Canvas canvas, ExitingBus bus, Offset origin, double side, double distance) {
    final t = bus.controller.value;
    final d = bus.arrow.direction;
    final heading = Offset(d.dc.toDouble(), d.dr.toDouble());
    final sideways = Offset(-heading.dy, heading.dx);
    final centre = origin + Offset(side / 2, side / 2);
    for (var i = 0; i < 7; i++) {
      final born = _split + i * .06;
      final age = (t - born) / .4;
      if (age <= 0 || age >= 1) continue;
      final spot = centre +
          heading *
                  (_position(born, distance) * side -
                      side * (bus.arrow.length - .7)) +
          sideways * ((i.isEven ? 1 : -1) * side * .1 * age);
      canvas.drawCircle(
        spot,
        side * (.1 + .26 * age),
        Paint()..color = const Color(0xFFB0B7C3).withValues(alpha: .45 * (1 - age)),
      );
    }
  }

  /// Centre of a vehicle whose head cell starts at [at].
  static Offset _centre(Arrow a, Offset at, double side) =>
      at +
      Offset(side / 2, side / 2) -
      Offset(a.direction.dc.toDouble(), a.direction.dr.toDouble()) *
          (side * (a.length - 1) / 2);

  /// The rectangle a vehicle covers.
  Rect _footprint(Arrow a, Offset at, double side) {
    final horizontal = a.direction.dc != 0;
    return Rect.fromCenter(
      center: _centre(a, at, side),
      width: (horizontal ? a.length : 1) * side,
      height: (horizontal ? 1 : a.length) * side,
    );
  }

  void _crate(Canvas canvas, Rect rect, double side) {
    final radius = Radius.circular(side * .1);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, side * .07)), radius),
        Paint()..color = const Color(0xFF546E7A));
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius),
        Paint()..color = const Color(0xFF90A4AE));
    final line = Paint()
      ..color = Colors.white54
      ..strokeWidth = side * .05;
    final inner = rect.deflate(side * .12);
    canvas.drawLine(inner.topLeft, inner.bottomRight, line);
    canvas.drawLine(inner.topRight, inner.bottomLeft, line);
  }

  /// [roll] is how far the bus has driven, in cells; it turns the tyres.
  /// Draws just the vehicle body. The parking lot reuses it.
  static void paintBody(Canvas canvas, Arrow a, Offset at, double side,
      {double roll = 0}) {
    final base = _palette[a.colorIndex % _palette.length];
    final angle = a.direction.index * pi / 2;
    final hh = (a.length - .16) / 2;
    final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: .6, height: 2 * hh),
        const Radius.circular(.13));

    canvas.save();
    final middle = _centre(a, at, side);
    canvas.translate(middle.dx, middle.dy);
    canvas.scale(side);

    void layer(double drop, void Function() draw) {
      canvas.save();
      canvas.translate(0, drop);
      canvas.rotate(angle);
      draw();
      canvas.restore();
    }

    layer(.09, () => canvas.drawRRect(body, Paint()..color = Colors.black26));
    layer(.05, () {
      canvas.drawRRect(
          body, Paint()..color = Color.lerp(base, Colors.black, .4)!);
    });
    layer(0, () {
      final tyre = Paint()..color = const Color(0xFF263238);
      final tread = Paint()
        ..color = const Color(0xFF78909C)
        ..strokeWidth = .018;
      for (final x in [-.31, .31]) {
        for (final y in [-hh + .17, hh - .17]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, y), width: .08, height: .18),
                const Radius.circular(.03)),
            tyre,
          );
          for (var i = 0; i < 3; i++) {
            final line = ((i * .06 - roll * .9) % .18) - .09;
            canvas.drawLine(
                Offset(x - .035, y + line), Offset(x + .035, y + line), tread);
          }
        }
      }
      canvas.drawRRect(
        body,
        Paint()
          ..shader = LinearGradient(
            colors: [Color.lerp(base, Colors.white, .4)!, base],
          ).createShader(body.outerRect),
      );
      final dark = Paint()..color = const Color(0xFF37474F);
      RRect r(double l, double t, double w, double h, double radius) =>
          RRect.fromRectAndRadius(
              Rect.fromLTWH(l, t, w, h), Radius.circular(radius));
      canvas.drawRRect(r(-.23, -hh + .05, .46, .15, .05), dark);
      canvas.drawRRect(r(-.23, hh - .15, .46, .09, .04), dark);
      canvas.drawRRect(r(-.2, -hh - .01, .4, .03, .015), dark);
      // Gloss, a darker outline and side windows seen from above.
      canvas.drawRRect(
          r(-.27, -hh + .1, .06, 2 * hh - .3, .03), Paint()..color = Colors.white24);
      canvas.drawRRect(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .02
          ..color = Color.lerp(base, Colors.black, .35)!,
      );
      final pane = Paint()..color = const Color(0xAA37474F);
      for (final x in [-.245, .245]) {
        for (var y = -hh + .27; y < hh - .3; y += .2) {
          canvas.drawRRect(r(x - .03, y, .06, .15, .02), pane);
        }
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, .03), width: .44, height: 2 * hh - .46),
            const Radius.circular(.07)),
        Paint()..color = Colors.white24,
      );
      canvas.drawRRect(
          r(-.08, hh - .25, .16, .06, .02), Paint()..color = Colors.white38);
      for (var i = 1; i < a.length; i++) {
        final y = i - a.length / 2;
        canvas.drawLine(Offset(-.2, y), Offset(.2, y),
            Paint()..color = Colors.white38..strokeWidth = .02);
      }
      canvas.drawPath(
        Path()
          ..moveTo(0, -.14)
          ..lineTo(.14, .01)
          ..lineTo(.05, .01)
          ..lineTo(.05, .13)
          ..lineTo(-.05, .13)
          ..lineTo(-.05, .01)
          ..lineTo(-.14, .01)
          ..close(),
        Paint()..color = Colors.white,
      );
      for (final x in [-.34, .34]) {
        canvas.drawCircle(Offset(x, -hh + .2), .04, dark);
      }
      final lamp = Paint()..color = const Color(0xFFFFF59D);
      final tail = Paint()..color = const Color(0xFFD32F2F);
      for (final x in [-.2, .2]) {
        canvas.drawCircle(Offset(x, -hh + .01), .04, lamp);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, hh), width: .1, height: .04),
                const Radius.circular(.015)),
            tail);
      }
    });
    canvas.restore();
  }

  void _bus(Canvas canvas, Arrow a, Offset at, double side,
      {double roll = 0}) {
    paintBody(canvas, a, at, side, roll: roll);

    if (a.iced) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            _footprint(a, at, side).deflate(side * .1),
            Radius.circular(side * .18)),
        Paint()..color = const Color(0x99BDEBFF),
      );
    }

    final icon = switch (a.type) {
      ArrowType.locked when board.cleared < a.unlockAfter => Icons.lock,
      ArrowType.chain when board.arrows.values.any((b) => b.id == a.needsId) =>
        Icons.link,
      ArrowType.ice when a.iced => Icons.ac_unit,
      ArrowType.switcher => Icons.sync,
      ArrowType.bomb => Icons.brightness_7,
      _ => null,
    };
    if (icon != null) {
      _icon(canvas, icon, _centre(a, at, side), side * .34);
    }
    if (a.type == ArrowType.locked && board.cleared < a.unlockAfter) {
      _text(canvas, '${a.unlockAfter - board.cleared}',
          _centre(a, at, side) + Offset(0, -side * .28), side * .26);
    }
  }

  void _icon(Canvas canvas, IconData icon, Offset centre, double size) =>
      _text(canvas, String.fromCharCode(icon.codePoint), centre, size,
          font: icon.fontFamily);

  void _text(Canvas canvas, String value, Offset centre, double size,
      {String? font}) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          shadows: const [Shadow(blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, centre - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) => true;
}
