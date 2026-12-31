import 'dart:math';

import 'package:flutter/material.dart';

import '../models/arrow.dart';
import 'vehicle_sprites.dart';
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
    // A raised rim that follows the level's shape, with a soft shadow. Each
    // layer is drawn for all cells first, so the pieces join into one outline.
    for (final (grow, drop, colour) in const [
      (.26, .24, Color(0x45202250)),
      (.22, .10, Color(0xFF4F54A3)),
      (.22, .0, Color(0xFF8A90D6)),
      (.13, .0, Color(0xFFFFFFFF)),
    ]) {
      final paint = Paint()..color = colour;
      for (final cell in cells) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                (origin(cell) & Size.square(side))
                    .inflate(side * grow)
                    .shift(Offset(0, side * drop)),
                Radius.circular(side * .24)),
            paint);
      }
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
        // The front is free for the key if this vehicle is also shut.
        final shut =
            a.type == ArrowType.locked && board.cleared < a.unlockAfter ||
                a.type == ArrowType.chain &&
                    board.arrows.values.any((b) => b.id == a.needsId);
        final at = _spot(a, offset, side, shut ? 1 : -1);
        final wanted = shake.isAnimating &&
            board.arrows.values.any((b) =>
                b.cell == shakingCell &&
                b.type == ArrowType.chain &&
                b.needsId == a.id);
        final pulse = wanted ? sin(shake.value * pi) : 0.0;
        canvas.drawCircle(
            at,
            side * (.32 + .3 * pulse),
            Paint()
              ..color = const Color(0xFFFFE066)
                  .withValues(alpha: .75 + .25 * pulse)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * .12));
        if (!_picture(canvas, 'bus_key', at, side * (.56 + .25 * pulse))) {
          _icon(canvas, Icons.vpn_key, at, side * .3);
        }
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

  /// [roll] is how far the bus has driven, in cells; it turns the wheels.
  /// Draws just the vehicle body. The parking lot reuses it.
  ///
  /// The board is flat, but each bus is seen a little from the front: the
  /// roof sits higher than the wheels, so a side wall with windows shows.
  static void paintBody(Canvas canvas, Arrow a, Offset at, double side,
      {double roll = 0}) {
    final base = _palette[a.colorIndex % _palette.length];
    final light = Color.lerp(base, Colors.white, .32)!;
    final shade = Color.lerp(base, Colors.black, .22)!;
    final line = Color.lerp(base, Colors.black, .45)!;
    final horizontal = a.direction.dc != 0;
    final half = (a.length - .1) / 2;
    final wall = horizontal ? .29 : .22; // height of the visible side

    // Everything below is in cells, with the middle of the bus at (0, 0).
    final whole = horizontal
        ? Rect.fromLTRB(-half, -.39, half, .37)
        : Rect.fromLTRB(-.31, -half, .31, half - .04);
    final roof =
        Rect.fromLTRB(whole.left, whole.top, whole.right, whole.bottom - wall);

    RRect round(Rect rect, double radius) =>
        RRect.fromRectAndRadius(rect, Radius.circular(radius));
    RRect box(double l, double t, double w, double h, double radius) =>
        round(Rect.fromLTWH(l, t, w, h), radius);

    final glass = Paint()..color = const Color(0xFF2F4A63);
    final shine = Paint()..color = const Color(0x66FFFFFF);
    final lamp = Paint()..color = const Color(0xFFFFF59D);
    final tail = Paint()..color = const Color(0xFFD32F2F);

    canvas.save();
    final middle = _centre(a, at, side);
    canvas.translate(middle.dx, middle.dy);
    canvas.scale(side);

    // Use the picture when there is one; the code below is the fallback.
    final roofMiddle = VehicleSprites.paint(canvas, a, base);
    if (roofMiddle != null) {
      // A small decal on the roof, outlined in the vehicle's own colour.
      canvas.translate(roofMiddle.dx, roofMiddle.dy);
      canvas.rotate(a.direction.index * pi / 2);
      // A small car has a small roof, so its arrow is shorter.
      if (a.length == 1) canvas.scale(.9, .65);
      // Long and slim: a narrow shaft with a small head.
      final sign = Path()
        ..moveTo(0, -.21)
        ..lineTo(.12, -.04)
        ..lineTo(.043, -.04)
        ..lineTo(.043, .2)
        ..lineTo(-.043, .2)
        ..lineTo(-.043, -.04)
        ..lineTo(-.12, -.04)
        ..close();
      canvas.drawPath(
          sign,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .045
            ..strokeJoin = StrokeJoin.round
            ..color = Color.lerp(base, Colors.black, .12)!);
      canvas.drawPath(sign, Paint()..color = const Color(0xF2FFFFFF));
      canvas.restore();
      return;
    }

    // Soft shadow on the road.
    canvas.drawRRect(round(whole.shift(const Offset(.04, .08)), .18),
        Paint()..color = const Color(0x40000000));

    // Wheels peek out under the side wall.
    final wheels = horizontal
        ? [
            Offset(-half + .24, whole.bottom),
            Offset(half - .24, whole.bottom),
          ]
        : [
            Offset(-.24, whole.bottom - .02),
            Offset(.24, whole.bottom - .02),
          ];
    void drawWheels() {
      for (final wheel in wheels) {
        canvas.drawCircle(wheel, .095, Paint()..color = const Color(0xFF232B33));
        canvas.drawCircle(wheel, .045, Paint()..color = const Color(0xFFCFD8DC));
        canvas.drawLine(
            wheel,
            wheel + Offset.fromDirection(roll * 9, .045),
            Paint()
              ..color = const Color(0xFF546E7A)
              ..strokeWidth = .02);
      }
    }

    // Body and side wall.
    canvas.drawRRect(round(whole, .17), Paint()..color = shade);
    canvas.drawRRect(
        round(whole, .17),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .025
          ..color = line);

    final top = roof.bottom + .035;
    if (horizontal) {
      // A row of side windows with a white stripe under them.
      final count = a.length * 2;
      final step = (2 * half - .2) / count;
      for (var i = 0; i < count; i++) {
        final x = -half + .1 + i * step;
        canvas.drawRRect(box(x + .015, top - .01, step - .03, .16, .035), glass);
        canvas.drawRect(
            Rect.fromLTWH(x + .04, top + .01, (step - .04) * .35, .035), shine);
      }
      canvas.drawRect(Rect.fromLTWH(-half + .04, top + .175, 2 * half - .08, .028),
          Paint()..color = Colors.white70);
    } else {
      // The end of the bus: windscreen and lamps facing us.
      canvas.drawRRect(box(-.23, top - .015, .46, .13, .035), glass);
      final facing = a.direction == Direction.down ? lamp : tail;
      for (final x in const [-.21, .21]) {
        canvas.drawCircle(Offset(x, top + .16), .035, facing);
      }
    }
    drawWheels();

    // Roof.
    canvas.drawRRect(
        round(roof, .17),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, base],
          ).createShader(roof));
    canvas.drawRRect(
        round(roof, .17),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .025
          ..color = line);
    canvas.drawRRect(
        round(roof.deflate(.075), .1), Paint()..color = const Color(0x33FFFFFF));

    // Windscreen on the roof edge shows which end is the front.
    final c = roof.center;
    switch (a.direction) {
      case Direction.right:
        canvas.drawRRect(
            box(roof.right - .17, roof.top + .07, .11, roof.height - .14, .04),
            glass);
      case Direction.left:
        canvas.drawRRect(
            box(roof.left + .06, roof.top + .07, .11, roof.height - .14, .04),
            glass);
      case Direction.up:
        canvas.drawRRect(box(-.23, roof.top + .06, .46, .13, .05), glass);
        for (final x in const [-.2, .2]) {
          canvas.drawCircle(Offset(x, roof.top + .025), .032, lamp);
        }
      case Direction.down:
        canvas.drawRRect(box(-.23, roof.bottom - .13, .46, .08, .035), glass);
    }

    if (!horizontal) {
      // Side windows along both edges of an upright bus.
      final from = roof.top + .22;
      final count = max(1, ((roof.bottom - .16 - from) / .2).floor());
      final step = (roof.bottom - .16 - from) / count;
      for (var i = 0; i < count; i++) {
        for (final x in const [-.275, .195]) {
          canvas.drawRRect(
              box(x, from + i * step + .02, .08, step - .04, .025), glass);
        }
      }
    }
    if (a.length > 1) {
      // Two vents, one on each side of the arrow.
      final offset = (a.length - 1) * .42;
      for (final sign in const [-1.0, 1.0]) {
        final at = horizontal
            ? c + Offset(sign * offset, 0)
            : c + Offset(0, sign * offset);
        final vent = round(
            Rect.fromCenter(center: at, width: .24, height: .24), .06);
        canvas.drawRRect(vent.shift(const Offset(0, .025)),
            Paint()..color = const Color(0x40000000));
        canvas.drawRRect(vent, Paint()..color = light);
        for (final y in const [-.045, .045]) {
          canvas.drawRect(
              Rect.fromCenter(
                  center: at + Offset(0, y), width: .15, height: .025),
              Paint()..color = shade);
        }
      }
    }

    // The big arrow.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(a.direction.index * pi / 2);
    final arrow = Path()
      ..moveTo(0, -.17)
      ..lineTo(.16, .01)
      ..lineTo(.065, .01)
      ..lineTo(.065, .15)
      ..lineTo(-.065, .15)
      ..lineTo(-.065, .01)
      ..lineTo(-.16, .01)
      ..close();
    canvas.drawPath(arrow.shift(const Offset(0, .02)), Paint()..color = line);
    canvas.drawPath(arrow, Paint()..color = Colors.white);
    canvas.restore();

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

    final locked =
        a.type == ArrowType.locked && board.cleared < a.unlockAfter;
    final chained = a.type == ArrowType.chain &&
        board.arrows.values.any((b) => b.id == a.needsId);
    if (chained) {
      // The chain swings like a rope when the bus is tapped.
      final swing = a.cell == shakingCell && shake.isAnimating
          ? sin(shake.value * pi * 8) * (1 - shake.value) * .12
          : 0.0;
      final middle = _footprint(a, at, side).center;
      final along =
          Offset(a.direction.dc.toDouble(), a.direction.dr.toDouble());
      // Long buses get two bands, a little in from the ends.
      final bands = a.length == 1
          ? [middle + Offset(0, side * .18)]
          : [
              for (final end in [-1, 1])
                middle + along * (end * side * (a.length / 2 - .5)),
            ];
      for (final band in bands) {
        _chain(canvas, a, band, side, .12 + swing);
      }
    }
    if (locked) {
      final spot = _spot(a, at, side, -1);
      if (!_picture(canvas, 'lock', spot, side * (a.length == 1 ? .46 : .54))) {
        _icon(canvas, Icons.lock, spot, side * .34);
      }
      final badge = spot + Offset(side * .2, -side * .18);
      canvas.drawCircle(badge, side * .17, Paint()..color = Colors.white);
      canvas.drawCircle(
          badge, side * .14, Paint()..color = const Color(0xFFE53935));
      _text(canvas, '${a.unlockAfter - board.cleared}', badge, side * .22);
    }
    final icon = switch (a.type) {
      ArrowType.ice when a.iced => Icons.ac_unit,
      ArrowType.switcher => Icons.sync,
      ArrowType.bomb => Icons.brightness_7,
      _ => null,
    };
    if (icon != null) {
      _icon(canvas, icon, _centre(a, at, side), side * .34);
    }
  }

  /// A point near the back (-1) or front (1), clear of the roof arrow.
  Offset _spot(Arrow a, Offset at, double side, int end) => a.length == 1
      ? _footprint(a, at, side).center + Offset(side * .18, side * .18)
      : _footprint(a, at, side).center +
      Offset(a.direction.dc.toDouble(), a.direction.dr.toDouble()) *
          (end * side * (a.length / 2 - .26));

  /// Draws one of the extra pictures; false if it did not load.
  bool _picture(Canvas canvas, String name, Offset centre, double width) {
    final sprite = VehicleSprites.extras[name];
    if (sprite == null) return false;
    final (image, source) = sprite;
    canvas.drawImageRect(
        image,
        source,
        Rect.fromCenter(
            center: centre,
            width: width,
            height: width * source.height / source.width),
        Paint()..filterQuality = FilterQuality.medium);
    return true;
  }

  /// Lays the chain across the vehicle. The picture is cut into thin slices
  /// placed along a curve, so it bends over the roof.
  void _chain(Canvas canvas, Arrow a, Offset centre, double side, double sag) {
    final sprite = VehicleSprites.extras['bus_chain'];
    if (sprite == null) {
      _icon(canvas, Icons.link, centre, side * .34);
      return;
    }
    final (image, source) = sprite;
    // Only the clasp and the links beside it, so the chain stays thick.
    final part = Rect.fromLTRB(source.left + source.width * .34, source.top,
        source.left + source.width * .66, source.bottom);
    // A small car is always wrapped level, low on its body.
    final horizontal = a.length > 1 && a.direction.dc != 0;
    final width = side * (horizontal ? .76 : .86);
    final height = width * part.height / part.width;
    const slices = 14;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    if (horizontal) canvas.rotate(pi / 2);
    for (var i = 0; i < slices; i++) {
      final t = (i + .5) / slices * 2 - 1; // -1 at one end, 1 at the other
      canvas.save();
      canvas.translate(t * width / 2, side * sag * (t * t - .5));
      canvas.rotate(atan(4 * side * sag * t / width));
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(part.left + part.width * i / slices, part.top,
              part.width / slices, part.height),
          Rect.fromCenter(
              center: Offset.zero,
              width: width / slices + 1,
              height: height),
          paint);
      canvas.restore();
    }
    canvas.restore();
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