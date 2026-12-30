import 'dart:math';

import 'package:flutter/material.dart';

import '../models/arrow.dart';
import '../models/lot_state.dart';
import 'board_painter.dart';

/// What the parking panel is animating right now.
class LotStep {
  const LotStep(this.event, this.group);
  final LotEvent event;

  /// The group that boards, for a boarding step.
  final RingGroup? group;

  static const arriveMs = 300;
  static const flyMs = 550;
  static const leaveMs = 250;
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
    required this.step,
    required this.clock,
    required this.idle,
    required this.patience,
  }) : super(repaint: Listenable.merge([clock, idle]));

  final List<RingGroup> ring;
  final int consumed;
  final int slots;
  final List<int?> parked;
  final LotStep? step;
  final Animation<double> clock;

  /// Loops all the time, so the waiting people never stand frozen.
  final Animation<double> idle;

  /// How long the front group has been waiting.
  final Stopwatch patience;

  static const colourNames = [
    'red', 'blue', 'green', 'yellow', 'purple', 'pink', 'teal', 'orange'
  ];

  /// The bubble shows the same words the voice says, in [colourNames] order.
  static const _hurryLines = [
    'Hurry up! We need the red bus!',
    'Come on! We need the blue bus!',
    'Hurry up, dear! We need the green bus!',
    'Please hurry! We want the yellow bus!',
    "Oh no, we're late! Send the purple bus!",
    'Hurry, hurry! We need the pink bus!',
    'Hey! We are still waiting for the teal bus!',
    'Hurry up! We need the orange bus!',
  ];

  /// How many groups are shown on the ring at once.
  static const visible = 12;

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

    final panel =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(w * .06));
    canvas.drawRRect(panel, Paint()..color = const Color(0x33FFFFFF));

    // Layout. Only the lower half of the ring is on screen: the loop is as
    // big as before, but its upper half sits above the panel and is clipped.
    final trackW = h / 3.25;
    final laneH = trackW;
    final laneTop = h - laneH;
    final ringBottom = trackW * 2;
    final r = trackW * 1.25;
    final centreY = trackW * .25;
    final cl = Rect.fromLTRB(w * .08 + trackW / 2, centreY - r,
        w * .92 - trackW / 2, centreY + r);
    final path = Path()
      ..moveTo(cl.center.dx, cl.bottom)
      ..lineTo(cl.right - r, cl.bottom)
      ..arcTo(
          Rect.fromCircle(center: Offset(cl.right - r, cl.center.dy), radius: r),
          pi / 2,
          -pi,
          false)
      ..lineTo(cl.left + r, cl.top)
      ..arcTo(
          Rect.fromCircle(center: Offset(cl.left + r, cl.center.dy), radius: r),
          -pi / 2,
          -pi,
          false)
      ..close();
    canvas.save();
    canvas.clipRRect(panel);
    final metric = path.computeMetrics().first;
    final length = metric.length;
    final slotLen = length / visible;

    final lane = Rect.fromLTWH(w * .04, laneTop, w * .92, laneH);
    final slotW = lane.width / slots;
    final busSide = min(slotW * .9, laneH * .85);
    Offset slotCentre(int i) =>
        Offset(lane.left + (i + .5) * slotW, lane.center.dy);
    var busSlot = 0;
    if (s != null) {
      final free = parked.indexOf(null);
      busSlot = s.event.slot >= 0 ? s.event.slot : (free >= 0 ? free : slots ~/ 2);
    }

    // The track: an island in the middle, a rim, the surface and a dashed line.
    final island = RRect.fromRectAndRadius(cl.deflate(trackW / 2 + 8),
        Radius.circular(max(0.0, r - trackW / 2 - 8)));
    canvas.drawRRect(
      island,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x66FFFFFF), Color(0x22FFFFFF)],
        ).createShader(island.outerRect),
    );
    for (final (extra, colour) in const [
      (16.0, Color(0xFF7C82C4)),
      (8.0, Color(0xFF9EA3D6)),
      (0.0, Color(0xFFE9EBFB)),
    ]) {
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = trackW + extra
            ..color = colour);
    }
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x22000000);
    for (var d = 0.0; d < length; d += slotLen / 2) {
      canvas.drawPath(metric.extractPath(d, d + slotLen / 5), dash);
    }

    // Passenger groups, front group first.
    final personSize = min(trackW * .19, slotLen * .18);
    for (var j = 0; j <= visible; j++) {
      final index = consumed + j;
      if (index >= ring.length) break;
      if (j == visible && shiftP <= 0) break;
      if (j == 0 && flyP >= 1) continue;
      final pos = j - shiftP;
      final d = ((pos / visible) * length) % length;
      final tangent = metric.getTangentForOffset(d)!;
      final u = tangent.vector;
      final group = ring[index];
      final colour = BoardPainter.colorOf(group.color);

      canvas.save();
      canvas.translate(tangent.position.dx, tangent.position.dy);
      canvas.rotate(atan2(u.dy, u.dx));
      final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: slotLen * .92, height: trackW * .92),
          Radius.circular(trackW * .3));
      canvas.drawRRect(pill, Paint()..color = colour.withValues(alpha: .35));
      canvas.drawRRect(
          pill,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = j == 0 ? 3.5 : 1.5
            ..color = j == 0 ? Colors.white : colour.withValues(alpha: .8));
      canvas.restore();

      // One big person for every three seats: 1, 2 or 3 of them, so each
      // face is easy to see. The middle one stands a little in front.
      final count = (group.size / 3).ceil();
      // 0 calm, 1 wondering, 2 angry. Only the front group loses patience.
      final waited = patience.elapsed.inSeconds;
      final mood = j != 0 || s != null ? 0 : (waited >= 14 ? 2 : (waited >= 7 ? 1 : 0));
      final people = <(Offset, double, int)>[];
      for (var i = 0; i < count; i++) {
        final lx = (i - (count - 1) / 2) * personSize * 1.65;
        final ly = count == 3 && i == 1 ? personSize * .45 : 0.0;
        var at = tangent.position + u * lx + Offset(0, ly);
        var radius = personSize;
        if (j == 0 && flyP > 0) {
          const stagger = .6;
          final tt = ((flyP * (1 + stagger)) - i / count * stagger)
              .clamp(0.0, 1.0)
              .toDouble();
          if (tt >= 1) continue;
          final end = slotCentre(busSlot);
          final control = Offset.lerp(at, end, .5)! + Offset(0, -trackW * .4);
          final e = Curves.easeIn.transform(tt);
          at = at * ((1 - e) * (1 - e)) +
              control * (2 * (1 - e) * e) +
              end * (e * e);
          radius = personSize * (1 - .5 * e);
        }
        people.add((at, radius, i));
      }
      people.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));
      for (final (at, radius, i) in people) {
        _person(canvas, at, radius, colour, mood,
            idle.value * pi * 2 + i * 1.7 + index);
      }
    }

    // Counter in the middle and a pointer in the colour of the front group.
    final left = ring.length - consumed - (flyP >= 1 ? 1 : 0);
    // A bus icon with the number, and in plain words what it counts.
    const ink = Color(0xFF4F54A3);
    _text(canvas, String.fromCharCode(Icons.directions_bus_rounded.codePoint),
        Offset(w / 2 - trackW * .3, trackW * .34), trackW * .42, ink,
        font: Icons.directions_bus_rounded.fontFamily);
    _text(canvas, '$left', Offset(w / 2 + trackW * .24, trackW * .34),
        trackW * .46, ink);
    final waited = patience.elapsed.inSeconds;
    if (s == null && waited >= 7 && consumed < ring.length) {
      final name = colourNames[ring[consumed].color % colourNames.length];
      final angry = waited >= 14;
      _bubble(
          canvas,
          angry
              ? _hurryLines[ring[consumed].color % _hurryLines.length]
              : 'Where is the $name bus?',
          Offset(w / 2, trackW * .76 + (angry ? sin(idle.value * pi * 16) * 2 : 0)),
          trackW * .2,
          BoardPainter.colorOf(ring[consumed].color));
    } else {
      _text(canvas, left == 1 ? 'bus to fill' : 'buses to fill',
          Offset(w / 2, trackW * .73), trackW * .2, const Color(0xFF6B70AE));
    }
    if (s != null && s.boards && s.event.combo >= 2 && flyP > 0) {
      final fade = (1 - shiftP).clamp(0.0, 1.0).toDouble();
      _text(
        canvas,
        'COMBO x${s.event.combo}',
        Offset(w * .7, trackW * (.6 - .25 * flyP)),
        trackW * .26,
        const Color(0xFFFFB300).withValues(alpha: fade),
      );
    }
    if (consumed < ring.length && flyP < 1) {
      final tip = Offset(cl.center.dx, ringBottom + trackW * .2);
      canvas.drawCircle(
        tip.translate(0, -trackW * .1),
        trackW * .35,
        Paint()
          ..color = BoardPainter.colorOf(ring[consumed].color).withValues(alpha: .55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackW * .25),
      );
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx - trackW * .22, tip.dy - trackW * .18)
          ..lineTo(tip.dx + trackW * .22, tip.dy - trackW * .18)
          ..lineTo(tip.dx, tip.dy)
          ..close(),
        Paint()..color = BoardPainter.colorOf(ring[consumed].color),
      );
    }

    canvas.restore();

    // Parking lane with a red and white kerb along the top.
    final laneShape = RRect.fromRectAndRadius(lane, Radius.circular(w * .04));
    canvas.save();
    canvas.clipRRect(laneShape);
    canvas.drawRect(
      lane,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA9AEDD), Color(0xFFC9CDF0)],
        ).createShader(lane),
    );
    for (var i = 0; i < 24; i++) {
      canvas.drawRect(
        Rect.fromLTWH(lane.left + i * lane.width / 24, lane.top,
            lane.width / 24, laneH * .07),
        Paint()..color = i.isEven ? const Color(0xFFE53935) : Colors.white,
      );
    }
    canvas.restore();
    for (var i = 0; i < slots; i++) {
      final spot = Rect.fromCenter(
          center: slotCentre(i), width: slotW * .88, height: laneH * .86);
      canvas.drawRRect(
          RRect.fromRectAndRadius(spot, Radius.circular(slotW * .12)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white70);
      final colour = parked[i];
      if (colour == null) {
        _text(canvas, 'P', slotCentre(i), busSide * .45, Colors.white38);
        continue;
      }
      final animated = s != null &&
          i == busSlot &&
          ((boards && s.event.slot == i) || (!boards && s.event.slot == i));
      if (animated) continue;
      _bus(canvas, colour, slotCentre(i), busSide);
    }

    // The bus that is arriving, loading or leaving.
    if (s != null) {
      final target = slotCentre(busSlot);
      final offscreen = w + busSide;
      var x = target.dx;
      if (s.arrives && arriveP < 1) {
        x = offscreen + (target.dx - offscreen) * Curves.easeOut.transform(arriveP);
      } else if (leaveP > 0) {
        x = target.dx + (offscreen - target.dx) * Curves.easeIn.transform(leaveP);
      }
      _bus(canvas, s.event.color, Offset(x, target.dy), busSide);
    }
  }

  void _bus(Canvas canvas, int colour, Offset centre, double side) {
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
          direction: Direction.up,
          colorIndex: colour,
          length: 1),
      centre - Offset(side / 2, side / 2),
      side,
    );
  }

  /// A little rounded person standing at [at]. The shirt and cap show the
  /// bus colour they are waiting for.
  void _person(Canvas canvas, Offset at, double r, Color colour, int mood,
      double beat) {
    final bob = sin(beat * (mood + 1)) * r * (mood == 2 ? .2 : .09);
    final top = at.translate(0, bob);
    final dark = Color.lerp(colour, Colors.black, .35)!;
    final light = Color.lerp(colour, Colors.white, .3)!;
    Paint limb(Color c, double width) => Paint()
      ..color = c
      ..strokeWidth = r * width
      ..strokeCap = StrokeCap.round;

    canvas.drawOval(
        Rect.fromCenter(
            center: at.translate(0, r * 1.25), width: r * 1.3, height: r * .4),
        Paint()..color = Colors.black26);
    for (final x in const [-.28, .28]) {
      canvas.drawLine(top + Offset(x * r, r * .55), at + Offset(x * r, r * 1.15),
          limb(const Color(0xFF37446B), .34));
    }
    // Arms: down when calm, waving when angry.
    final wave = sin(beat * 4) * r * .2;
    for (final side in const [-1.0, 1.0]) {
      final hand = mood == 2
          ? Offset(side * r, -r * .55 + wave * side)
          : mood == 1 && side > 0
              ? Offset(r * .55, -r * .35)
              : Offset(side * r * .82, r * .5);
      canvas.drawLine(
          top + Offset(side * r * .45, 0), top + hand, limb(dark, .28));
      canvas.drawCircle(top + hand, r * .17, Paint()..color = _skin);
    }
    final body = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: top.translate(0, r * .22), width: r * 1.15, height: r * .95),
        Radius.circular(r * .42));
    canvas.drawRRect(body, Paint()..color = dark);
    canvas.drawRRect(body.deflate(r * .09), Paint()..color = colour);

    final head = top.translate(0, -r * .65);
    canvas.drawCircle(head, r * .6, Paint()..color = _skin);
    // Cap with a small shine for a rounded, 3D feel.
    canvas.drawArc(Rect.fromCircle(center: head, radius: r * .64), pi, pi, true,
        Paint()..color = colour);
    canvas.drawCircle(head + Offset(-r * .24, -r * .36), r * .13,
        Paint()..color = light);
    final ink = Paint()..color = const Color(0xFF263238);
    for (final x in const [-.22, .22]) {
      canvas.drawCircle(head + Offset(x * r, r * .12), r * .09, ink);
      if (mood == 2) {
        canvas.drawLine(head + Offset(x * r * 1.7, -r * .1),
            head + Offset(x * r * .4, r * .03), limb(ink.color, .09));
      }
    }
    canvas.drawCircle(head + Offset(0, r * .36), r * (mood == 0 ? .07 : .11), ink);
  }

  static const _skin = Color(0xFFFFD2A6);

  void _bubble(
      Canvas canvas, String value, Offset centre, double size, Color colour) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF26305C)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: centre,
            width: text.width + size * 1.4,
            height: text.height + size * .5),
        Radius.circular(size));
    final tail = Path()
      ..moveTo(centre.dx - size * .5, box.bottom - 1)
      ..lineTo(centre.dx, box.bottom + size * .6)
      ..lineTo(centre.dx + size * .5, box.bottom - 1)
      ..close();
    canvas.drawPath(tail, Paint()..color = colour);
    canvas.drawRRect(box, Paint()..color = Colors.white);
    canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colour);
    text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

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