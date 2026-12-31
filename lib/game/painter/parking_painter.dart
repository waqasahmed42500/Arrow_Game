import 'dart:math';

import 'package:flutter/material.dart';

import '../models/arrow.dart';
import '../models/lot_state.dart';
import 'board_painter.dart';
import 'vehicle_sprites.dart';

/// What the parking panel is animating right now.
class LotStep {
  const LotStep(this.event, this.group);
  final LotEvent event;

  /// The group that boards, for a boarding step.
  final RingGroup? group;

  static const arriveMs = 500;
  static const flyMs = 700;
  static const leaveMs = 350;
  static const shiftMs = 350;

  bool get boards => event.type == LotEventType.board;

  /// A bus from the board drives in first; a parked bus is already there.
  bool get arrives => !boards || event.slot < 0;

  int get duration =>
      (arrives ? arriveMs : 0) + (boards ? flyMs + leaveMs + shiftMs : 0);
}

/// The ring of waiting passengers and the row of parking slots below it.
class ParkingPainter extends CustomPainter {
  ParkingPainter({
    required this.ring,
    required this.consumed,
    required this.slots,
    required this.parked,
    this.lengths = const {},
    required this.step,
    required this.clock,
    required this.idle,
    required this.patience,
  }) : super(repaint: Listenable.merge([clock, idle]));

  final List<RingGroup> ring;
  final int consumed;
  final int slots;
  final List<int?> parked;
  final Map<int, int> lengths;
  final LotStep? step;
  final Animation<double> clock;

  /// Loops all the time, so the waiting people never stand frozen.
  final Animation<double> idle;

  /// How long the front group has been waiting.
  final Stopwatch patience;

  static const colourNames = [
    'red', 'blue', 'green', 'yellow', 'purple', 'pink', 'teal', 'orange'
  ];

  /// How many groups are shown on the ring at once.
  static const visible = 7;

  /// Where the groups stand on ring_platform_half.png (1536 x 450), front
  /// first, running round the loop.
  static const _spots = [
    Offset(768, 355), Offset(525, 288), Offset(325, 236), Offset(170, 145),
    Offset(1366, 145), Offset(1211, 236), Offset(1011, 288),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = step;
    final t = clock.value * (s?.duration ?? 1);
    double phase(double from, double length) => length <= 0
        ? 1
        : ((t - from) / length).clamp(0.0, 1.0).toDouble();
    final boards = s?.boards ?? false;
    final arriveLen = (s != null && s.arrives) ? LotStep.arriveMs * 1.0 : 0.0;
    final arriveP = phase(0, arriveLen);
    final flyP = boards ? phase(arriveLen, LotStep.flyMs * 1.0) : 0.0;
    final leaveP =
        boards ? phase(arriveLen + LotStep.flyMs, LotStep.leaveMs * 1.0) : 0.0;
    final shiftP = boards
        ? phase(arriveLen + LotStep.flyMs + LotStep.leaveMs,
            LotStep.shiftMs * 1.0)
        : 0.0;

    // The platform fills the top, the parking lane sits under its road.
    final ringH = min(w * .335, h * .72);
    final laneTop = ringH;
    final laneH = h - laneTop;
    final trackW = laneH;
    final lane = Rect.fromLTRB(w * .02, laneTop, w * .98, h);
    final roadTop = w * .133, roadBottom = w * .18;
    final sideW = (lane.width - roadBottom) / 2;
    final leftN = slots ~/ 2;
    final slotW = sideW / max(1, slots - leftN);
    final busSide = min(slotW * .95, laneH * .85);
    Offset slotCentre(int i) => Offset(
        i < leftN
            ? lane.left + sideW - (leftN - i - .5) * slotW
            : lane.right - sideW + (i - leftN + .5) * slotW,
        lane.center.dy);
    // Where a bus waits for its passengers, at the foot of the ramp.
    final stop = Offset(w / 2, ringH * 1.02);
    // A parked bus first drives to the stop, then its passengers get in.
    final fromSlot = s != null && s.boards && !s.arrives && s.event.slot >= 0;
    final driveP = fromSlot ? (flyP / .45).clamp(0.0, 1.0).toDouble() : 1.0;
    final getInP =
        fromSlot ? ((flyP - .45) / .55).clamp(0.0, 1.0).toDouble() : flyP;
    var busSlot = 0;
    if (s != null) {
      final free = parked.indexOf(null);
      busSlot = s.event.slot >= 0 ? s.event.slot : (free >= 0 ? free : slots ~/ 2);
    }

    // Kept inside the panel, so neither side is cut off.
    // The crescent sits low, leaving the hollow above it for the sign.
    final ringRect = Rect.fromLTRB(
        0, ringH - min(w * 450 / 1536, ringH * .875), w, ringH);
    final platform = VehicleSprites.extras['ring_platform_half']?.$1;
    if (platform != null) {
      canvas.drawImageRect(
          platform,
          Rect.fromLTWH(
              0, 0, platform.width.toDouble(), platform.height.toDouble()),
          ringRect,
          Paint()..filterQuality = FilterQuality.medium);
    }

    // One road from the gate on the platform down to the parking bays. It is
    // drawn over the road in the picture, and under the people.
    _road(canvas, w, ringRect.top + ringRect.height * 207 / 450,
        laneTop + laneH * .94, roadTop, roadBottom - w * .044, laneTop);

    Offset onPlatform(Offset p) => Offset(
        ringRect.left + p.dx / 1536 * ringRect.width,
        ringRect.top + p.dy / 450 * ringRect.height);
    final n = _spots.length;
    final groups = <(Offset, int, int)>[]; // feet, place in queue, ring index
    for (var j = 0; j <= n; j++) {
      final index = consumed + j;
      if (index >= ring.length) break;
      if (j == 0 && flyP >= 1) continue;
      var pos = max(0.0, j - shiftP);
      if (pos > n - .6) continue;
      pos = min(pos, n - 1.0);
      // Behind the building they step straight across.
      if (pos > 3 && pos < 4) pos = pos.roundToDouble();
      final a = pos.floor();
      final b = min(a + 1, n - 1);
      groups.add(
          (onPlatform(Offset.lerp(_spots[a], _spots[b], pos - a)!), j, index));
    }
    // Far groups first, so that nearer ones stand in front.
    groups.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));

    final waited = patience.elapsed.inSeconds;
    for (final (feet, j, index) in groups) {
      final group = ring[index];
      final colour = BoardPainter.colorOf(group.color);
      // Smaller at the back than at the front.
      final r = w * .035 * (.75 + .45 * feet.dy / ringH);
      final pad =
          Rect.fromCenter(center: feet, width: r * 4.1, height: r * 1.7);
      canvas.drawOval(pad, Paint()..color = colour.withValues(alpha: .45));
      canvas.drawOval(
          pad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = j == 0 ? 3 : 1.5
            ..color = j == 0 ? Colors.white : colour);

      final count = (group.size / 3).ceil();
      final mood =
          j != 0 || s != null ? 0 : (waited >= 14 ? 2 : (waited >= 7 ? 1 : 0));
      final people = <(Offset, double, int)>[];
      for (var i = 0; i < count; i++) {
        var at = feet +
            Offset((i - (count - 1) / 2) * r * 1.25,
                -r * 1.25 + (count == 3 && i == 1 ? r * .45 : 0));
        var radius = r;
        if (j == 0 && getInP > 0) {
          const stagger = .6;
          final tt = ((getInP * (1 + stagger)) - i / count * stagger)
              .clamp(0.0, 1.0)
              .toDouble();
          if (tt >= 1) continue;
          final end = stop;
          final control = Offset.lerp(at, end, .5)! + Offset(0, -trackW * .5);
          final e = Curves.easeIn.transform(tt);
          at = at * ((1 - e) * (1 - e)) +
              control * (2 * (1 - e) * e) +
              end * (e * e);
          radius = r * (1 - .4 * e);
        }
        people.add((at, radius, i));
      }
      people.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));
      for (final (at, radius, i) in people) {
        _person(canvas, at, radius, colour, mood,
            idle.value * pi * 2 + i * 1.7 + index, index + i);
      }
    }

    if (consumed < ring.length) {
      final id = ring[consumed].color % colourNames.length;
      final colour = BoardPainter.colorOf(ring[consumed].color);
      final name = '${colourNames[id][0].toUpperCase()}'
          '${colourNames[id].substring(1)}';
      // The sign that names the bus wanted next; it stays up all the time.
      final shake = s == null && waited >= 7
          ? sin(idle.value * pi * 16) * (waited >= 14 ? 4 : 2)
          : 0.0;
      final middle = Offset(w / 2 + shake, w * .06);
      final bright = Color.lerp(colour, Colors.white, .2)!;
      final sign = RRect.fromRectAndRadius(
          Rect.fromCenter(center: middle, width: w * .34, height: w * .115),
          Radius.circular(w * .025));
      canvas.drawRRect(
          sign.shift(Offset(0, w * .012)), Paint()..color = Colors.black38);
      canvas.drawRRect(sign, Paint()..color = const Color(0xFF17224A));
      canvas.drawRRect(
          sign,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFC9D3E8));
      _text(canvas, 'Next Bus:', middle.translate(0, -w * .032), w * .033,
          Colors.white);
      _text(
          canvas,
          String.fromCharCode(Icons.directions_bus_rounded.codePoint),
          middle.translate(-w * .12, w * .022),
          w * .06,
          bright,
          font: Icons.directions_bus_rounded.fontFamily);
      _text(canvas, name, middle.translate(w * .035, w * .022), w * .052,
          bright);
      if (flyP < 1) {
        final tip = Offset(w / 2, middle.dy + w * .085);
        canvas.drawPath(
          Path()
            ..moveTo(tip.dx - w * .022, tip.dy - w * .016)
            ..lineTo(tip.dx + w * .022, tip.dy - w * .016)
            ..lineTo(tip.dx, tip.dy + w * .008)
            ..close(),
          Paint()..color = colour,
        );
      }
    }
    if (s != null && s.boards && s.event.combo >= 2 && flyP > 0) {
      final fade = (1 - shiftP).clamp(0.0, 1.0).toDouble();
      _text(
        canvas,
        'COMBO x${s.event.combo}',
        Offset(w * .72, ringH * (.62 - .12 * flyP)),
        w * .045,
        const Color(0xFFFFB300).withValues(alpha: fade),
      );
    }

    for (final left in const [true, false]) {
      final area = Rect.fromLTWH(left ? lane.left : lane.right - sideW,
          lane.top + laneH * .06, sideW, laneH * .88);
      final shape = RRect.fromRectAndRadius(area, Radius.circular(w * .025));
      // A darker copy below makes the slab look raised.
      canvas.drawRRect(shape.shift(Offset(0, laneH * .1)),
          Paint()..color = const Color(0xFF6F74AC));
      canvas.drawRRect(shape, Paint()..color = const Color(0xFFB4B9E4));
      for (var i = 0; i < 9; i++) {
        canvas.drawRect(
          Rect.fromLTWH(area.left + 6 + i * (area.width - 12) / 9, area.top,
              (area.width - 12) / 9, laneH * .07),
          Paint()..color = i.isEven ? const Color(0xFFE53935) : Colors.white,
        );
      }
    }
    for (var i = 0; i < slots; i++) {
      final spot = Rect.fromCenter(
          center: slotCentre(i), width: slotW * .86, height: laneH * .92);
      canvas.drawRRect(
          RRect.fromRectAndRadius(spot, Radius.circular(slotW * .12)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white);
      final colour = parked[i];
      if (colour == null) {
        _text(canvas, 'P', slotCentre(i), busSide * .45, Colors.white70);
        continue;
      }
      if (s != null && s.event.slot == i) continue;
      // A parked bus stays inside its space.
      final length = min(lengths[i] ?? 1, 2);
      _bus(canvas, colour, slotCentre(i),
          min(busSide, laneH * (length == 2 ? .6 : .85)),
          length: length);
    }

    if (s == null) return;
    final cells = s.event.length;
    // A long bus waits a little lower, so it does not hide the people.
    final halt = stop.translate(0, busSide * (cells * _shrink(cells) - 1) / 2);
    final below = Offset(w / 2, h + busSide * 2);
    final gate = Offset(w / 2, lane.center.dy);
    if (!s.boards) {
      // Up the road, then sideways into its space.
      final target = slotCentre(busSlot);
      final v = Curves.easeInOut.transform(arriveP);
      if (v < .5) {
        _bus(canvas, s.event.color, Offset.lerp(below, gate, v * 2)!, busSide,
            length: cells);
      } else {
        _bus(canvas, s.event.color, Offset.lerp(gate, target, v * 2 - 1)!,
            busSide,
            length: cells,
            facing: v >= 1
                ? Direction.up
                : (target.dx < gate.dx ? Direction.left : Direction.right));
      }
    } else if (leaveP > 0) {
      // Full, so it drives off into the station.
      final v = Curves.easeIn.transform(leaveP);
      if (v >= 1) return;
      canvas.saveLayer(
          null, Paint()..color = Colors.black.withValues(alpha: 1 - v));
      _bus(canvas, s.event.color,
          Offset.lerp(halt, Offset(w / 2, ringH * .66), v)!,
          busSide * (1.15 - .55 * v),
          length: cells);
      canvas.restore();
    } else if (fromSlot && driveP < 1) {
      final start = slotCentre(busSlot);
      final v = Curves.easeInOut.transform(driveP);
      if (v < .5) {
        _bus(canvas, s.event.color, Offset.lerp(start, gate, v * 2)!, busSide,
            length: cells,
            facing: start.dx < gate.dx ? Direction.right : Direction.left);
      } else {
        _bus(canvas, s.event.color, Offset.lerp(gate, halt, v * 2 - 1)!,
            busSide * (1 + .15 * (v * 2 - 1)),
            length: cells);
      }
    } else {
      final v = s.arrives ? Curves.easeOut.transform(arriveP) : 1.0;
      _bus(canvas, s.event.color, Offset.lerp(below, halt, v)!, busSide * 1.15,
          length: cells);
    }
  }

  /// Narrow at the far end and wide at the near one, with raised kerbs.
  void _road(Canvas canvas, double w, double top, double bottom, double narrow,
      double wide, double arrowTop) {
    final mid = w / 2;
    Path shape(double extra) => Path()
      ..moveTo(mid - narrow / 2 - extra, top)
      ..lineTo(mid + narrow / 2 + extra, top)
      ..lineTo(mid + wide / 2 + extra, bottom)
      ..lineTo(mid - wide / 2 - extra, bottom)
      ..close();
    canvas.drawPath(shape(w * .022).shift(Offset(0, w * .012)),
        Paint()..color = const Color(0xFF5E6488));
    canvas.drawPath(shape(w * .022), Paint()..color = const Color(0xFFDDE1F0));
    canvas.drawPath(
      shape(0),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF767C8C), Color(0xFF4C5163)],
        ).createShader(Rect.fromLTRB(0, top, w, bottom)),
    );
    final arrow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * .009
      ..color = Colors.white70;
    for (var i = 0; i < 3; i++) {
      final y = arrowTop + (bottom - arrowTop) * (.12 + .27 * i);
      final half = w * (.02 + .006 * i);
      canvas.drawPath(
          Path()
            ..moveTo(mid - half, y + half * .7)
            ..lineTo(mid, y)
            ..lineTo(mid + half, y + half * .7),
          arrow);
    }
  }

  void _bus(Canvas canvas, int colour, Offset centre, double side,
      {Direction facing = Direction.up, int length = 1}) {
    // Longer vehicles are drawn a bit narrower so that they fit a space.
    final cell = side * _shrink(length);
    final along = Offset(facing.dc.toDouble(), facing.dr.toDouble());
    canvas.drawOval(
      Rect.fromCenter(
          center: centre.translate(0, side * .34),
          width: side * .75,
          height: side * .2),
      Paint()..color = Colors.black26,
    );
    BoardPainter.paintBody(
      canvas,
      Arrow(
          id: 0,
          cell: 0,
          direction: facing,
          colorIndex: colour,
          length: length),
      centre -
          Offset(cell / 2, cell / 2) +
          along * (cell * (length - 1) / 2),
      cell,
    );
  }

  static double _shrink(int length) =>
      const [1.0, .76, .63, .54][length.clamp(1, 4) - 1];


  /// Polished, friendly 2.5D passenger with clearer silhouette and layered details.
  void _person(Canvas canvas, Offset at, double r, Color colour, int mood,
      double beat, int look) {
    final bob =
        sin(beat * (mood == 2 ? 1.7 : 1.0)) * r * (mood == 2 ? .13 : .055);
    final top = at.translate(0, bob);
    const ink = Color(0xFF30283B);
    final dark = Color.lerp(colour, const Color(0xFF252744), .58)!;
    final light = Color.lerp(colour, Colors.white, .32)!;
    final skin = _skinFor(look);

    Paint fill(Color c) => Paint()..color = c;

    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    Rect oval(Offset c, double w, double h) =>
        Rect.fromCenter(center: c, width: r * w, height: r * h);

    Paint gradient(Color c, Rect area) => Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.35, -.55),
        radius: 1.05,
        colors: [
          Color.lerp(c, Colors.white, .42)!,
          c,
          Color.lerp(c, Colors.black, .24)!,
        ],
        stops: const [0, .58, 1],
      ).createShader(area);

    // Ground shadow and shoes.
    canvas.drawOval(
      oval(at.translate(0, r * 1.22), 1.75, .48),
      fill(const Color(0x440E1635))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .16),
    );

    for (final side in const [-1.0, 1.0]) {
      final legStart = top + Offset(side * r * .25, r * .56);
      final foot = at + Offset(side * r * .36, r * 1.13);

      canvas.drawLine(
          legStart, foot, stroke(const Color(0xFF394568), .25));

      final shoe = oval(foot.translate(side * r * .08, r * .04), .56, .28);
      canvas.drawOval(shoe, gradient(const Color(0xFF41445D), shoe));

      canvas.drawLine(
        foot.translate(-r * .12, r * .01),
        foot.translate(r * .12, r * .01),
        stroke(Colors.white.withValues(alpha: .48), .045),
      );
    }

    // Jacket body.
    final body = RRect.fromRectAndRadius(
      oval(top.translate(0, r * .27), 1.2, .98),
      Radius.circular(r * .34),
    );

    canvas.drawRRect(body, gradient(dark, body.outerRect));
    canvas.drawRRect(
        body, stroke(Colors.white.withValues(alpha: .32), .055));

    final collar = Path()
      ..moveTo(top.dx - r * .28, top.dy - r * .08)
      ..lineTo(top.dx, top.dy + r * .17)
      ..lineTo(top.dx + r * .28, top.dy - r * .08);

    canvas.drawPath(collar, stroke(light, .12));

    canvas.drawLine(
      top.translate(0, r * .12),
      top.translate(0, r * .67),
      stroke(Colors.white.withValues(alpha: .28), .045),
    );

    canvas.drawCircle(
        top.translate(-r * .32, r * .22),
        r * .055,
        fill(Colors.white.withValues(alpha: .62)));

    // Arms and hands.
    final wave = sin(beat * 3.2) * r * .13;

    for (final side in const [-1.0, 1.0]) {
      final shoulder = top + Offset(side * r * .43, r * .02);

      final hand = mood == 2
          ? top + Offset(side * r * .78, -r * .43 + wave * side)
          : top + Offset(side * r * .78, r * .42);

      canvas.drawLine(shoulder, hand, stroke(dark, .31));
      canvas.drawLine(
          shoulder, hand, stroke(light.withValues(alpha: .72), .12));

      canvas.drawCircle(
        hand,
        r * .105,
        gradient(
          skin,
          Rect.fromCircle(center: hand, radius: r * .12),
        ),
      );
    }

    final head = top.translate(0, -r * .73);

    const hairColours = [
      Color(0xFF51352F),
      Color(0xFF252333),
      Color(0xFF8A5132),
      Color(0xFFB17A42),
    ];

    final hair = hairColours[(look ~/ 3) % hairColours.length];
    final style = look % 4;
    final face = Rect.fromCircle(center: head, radius: r * .77);

    // Ears.
    for (final side in const [-1.0, 1.0]) {
      final ear = Rect.fromCircle(
        center: head + Offset(side * r * .72, r * .05),
        radius: r * .16,
      );
      canvas.drawOval(ear, gradient(skin, ear));
    }

    // Hair buns for one character variation.
    final hairCap = Rect.fromCircle(center: head, radius: r * .83);

    if (style == 2) {
      for (final side in const [-1.0, 1.0]) {
        final bun = Rect.fromCircle(
          center: head + Offset(side * r * .62, -r * .55),
          radius: r * .27,
        );
        canvas.drawCircle(
            bun.center, bun.width / 2, gradient(hair, bun));
      }
    }

    // Face first, then hair fringe so the fringe remains visible.
    canvas.drawOval(face, gradient(skin, face));
    canvas.drawOval(face, stroke(const Color(0x663A2632), .045));

    canvas.drawArc(hairCap, pi, pi, true, gradient(hair, hairCap));

    final fringe = Path()
      ..moveTo(head.dx - r * .78, head.dy - r * .08)
      ..quadraticBezierTo(
          head.dx - r * .48,
          head.dy - r * .86,
          head.dx + r * .12,
          head.dy - r * .72)
      ..quadraticBezierTo(
          head.dx + r * .72,
          head.dy - r * .62,
          head.dx + r * .78,
          head.dy - r * .08)
      ..quadraticBezierTo(
          head.dx + r * .28,
          head.dy - r * .36,
          head.dx - r * .05,
          head.dy - r * .25)
      ..quadraticBezierTo(
          head.dx - r * .42,
          head.dy - r * .08,
          head.dx - r * .78,
          head.dy - r * .08)
      ..close();

    canvas.drawPath(fringe, gradient(hair, hairCap));

    canvas.drawCircle(
        head.translate(-r * .25, -r * .36),
        r * .12,
        fill(Colors.white.withValues(alpha: .38)));

    // Eyes, eyebrows and expressions.
    final blink = mood == 0 && sin(beat * .7) > .975;

    for (final side in const [-1.0, 1.0]) {
      final eye = head + Offset(side * r * .27, r * .12);

      final browStart = eye.translate(-r * .10, -r * .17);
      final browEnd = eye.translate(r * .10, -r * .19);

      canvas.drawLine(browStart, browEnd, stroke(hair, .075));

      if (blink) {
        canvas.drawLine(
          eye.translate(-r * .10, 0),
          eye.translate(r * .10, 0),
          stroke(ink, .075),
        );
      } else {
        final eyeRect = oval(eye, .20, .28);
        canvas.drawOval(eyeRect, fill(ink));

        canvas.drawCircle(
            eye.translate(-r * .035, -r * .055),
            r * .045,
            fill(Colors.white));
      }

      canvas.drawOval(
        oval(head + Offset(side * r * .48, r * .34), .22, .105),
        fill(const Color(0x44F05D83)),
      );
    }

    // Mouth.
    final mouth = head.translate(0, r * .40);

    if (mood == 0) {
      canvas.drawArc(
        oval(mouth.translate(0, -r * .035), .27, .19),
        .12,
        pi - .24,
        false,
        stroke(ink, .065),
      );
    } else {
      canvas.drawOval(oval(mouth, .15, .18), fill(ink));
    }

    // Impatient expression.
    if (mood == 2) {
      canvas.drawLine(
        head.translate(-r * .43, -r * .02),
        head.translate(-r * .18, -r * .09),
        stroke(ink.withValues(alpha: .8), .055),
      );

      canvas.drawLine(
        head.translate(r * .18, -r * .09),
        head.translate(r * .43, -r * .02),
        stroke(ink.withValues(alpha: .8), .055),
      );
    }
  }

  static Color _skinFor(int look) {
    const tones = [
      Color(0xFFFFD2A6),
      Color(0xFFE8B58E),
      Color(0xFFC98765),
      Color(0xFF9D684F),
    ];

    return tones[look % tones.length];
  }

  static const _skin = Color(0xFFFFD2A6);

  void _text(
      Canvas canvas, String value, Offset centre, double size, Color colour,
      {String? font}) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style:
            TextStyle(
            fontFamily: font,
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: colour),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, centre - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(ParkingPainter oldDelegate) => true;
}