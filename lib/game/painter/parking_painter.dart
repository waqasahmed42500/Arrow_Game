import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/arrow.dart';
import '../models/lot_state.dart';
import 'board_painter.dart';
import 'vehicle_sprites.dart';

class LotStep {
  const LotStep(this.event, this.group);

  final LotEvent event;
  final RingGroup? group;

  static const arriveMs = 500;
  static const flyMs = 700;
  static const leaveMs = 350;
  static const shiftMs = 350;

  bool get boards => event.type == LotEventType.board;
  bool get arrives => !boards || event.slot < 0;

  int get duration =>
      (arrives ? arriveMs : 0) + (boards ? flyMs + leaveMs + shiftMs : 0);
}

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
    this.background,
  }) : super(repaint: Listenable.merge([clock, idle]));

  final List<RingGroup> ring;
  final int consumed;
  final int slots;
  final List<int?> parked;
  final Map<int, int> lengths;
  final LotStep? step;
  final Animation<double> clock;
  final Animation<double> idle;
  final Stopwatch patience;

  /// Scenery behind the passenger platform (passenger_bg.png).
  final ui.Image? background;

  static const colourNames = [
    'red',
    'blue',
    'green',
    'yellow',
    'purple',
    'pink',
    'teal',
    'orange',
  ];

  static const visible = 7;

  // Keep the passenger platform as it is. Only the lower parking deck uses
  // this subtle forward perspective: the far edge stays narrow and the near
  // edge becomes slightly wider.
  static const double _perspectiveDepth = .045;
  static const double _parkingAngle = 0.0;
  static const double _parkingScaleY = .96;

  static double _perspectiveVerticalScale(
    double height,
    double ringH,
    double laneH,
  ) {
    final pivotY = ringH * .52;
    final bottomCorrection =
        (height - pivotY) * (1 / _parkingScaleY - 1);
    return (1 + bottomCorrection / laneH) * (1 - _perspectiveDepth);
  }

  /// Applies the same lower-deck perspective to coordinates used by overlays.
  static Offset _parkingPerspectivePoint(Size size, Offset point) {
    final w = size.width;
    final h = size.height;
    final ringH = min(w * .335, h * .62);
    final laneH = max(1.0, h - ringH);
    final localY = point.dy - ringH;
    final denominator = 1 - (_perspectiveDepth / laneH) * localY;
    final yScale = _perspectiveVerticalScale(h, ringH, laneH);

    final projected = Offset(
      w / 2 + (point.dx - w / 2) / denominator,
      ringH + yScale * localY / denominator,
    );

    final pivotY = ringH * .52;
    final dx = (projected.dx - w / 2) * .95;
    final dy = projected.dy - pivotY;
    final c = cos(_parkingAngle);
    final s = sin(_parkingAngle);

    return Offset(
      w / 2 + dx * c - (_parkingScaleY * dy) * s,
      pivotY + dx * s + (_parkingScaleY * dy) * c,
    );
  }

  /// Starts the shared transform for the road, parking bays and every car.
  /// Keeping them in one coordinate space prevents animation/overlay drift.
  static void _saveParkingPerspective(
    Canvas canvas,
    double w,
    double h,
    double ringH,
  ) {
    final laneH = max(1.0, h - ringH);
    final pivotY = ringH * .52;
    final p = _perspectiveDepth / laneH;
    final yScale = _perspectiveVerticalScale(h, ringH, laneH);

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, ringH - 8, w, h + 8));

    // Match the existing subtle angle/vertical correction at the platform
    // edge, then apply a projective transform only below the passenger deck.
    canvas.translate(w / 2, pivotY);
    canvas.rotate(_parkingAngle);
    canvas.scale(.95, _parkingScaleY);
    canvas.translate(-w / 2, -pivotY);

    canvas.translate(w / 2, ringH);
    canvas.transform(Float64List.fromList([
      1, 0, 0, 0,
      0, yScale, 0, -p,
      0, 0, 1, 0,
      0, 0, 0, 1,
    ]));
    canvas.translate(-w / 2, -ringH);
  }

  // Passenger foot anchors follow the platform depth:
  // rear row sits farther back, while front row stays near the road.
  static const _spots = [
    Offset(768, 330),
    Offset(525, 275), // Left second: 30 neeche
    Offset(290, 200), // Left upper: 20 neeche
    Offset(145, 95), // Far left: 13 neeche
    Offset(1395, 95), // Far right: 13 neeche
    Offset(1245, 200), // Right upper: 20 neeche
    Offset(1011, 275), // Right second: 30 neeche
  ];

  /// The middle of parking space [i] on a panel of [size]; it follows the
  /// layout in [paint].
  static Offset slotSpot(Size size, int slots, int i) {
    final w = size.width, h = size.height;
    final top = min(w * .335, h * .62);
    final left = w * .02, right = w * .98;
    final sideW = (right - left - w * .16) / 2;
    final leftN = slots ~/ 2;
    final slotW = sideW / max(1, slots - leftN);
    final point = Offset(
      i < leftN
          ? left + sideW - (leftN - i - .5) * slotW
          : right - sideW + (i - leftN + .5) * slotW,
      (top + h) / 2,
    );
    return _parkingPerspectivePoint(Size(w, h), point);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Premium soft glass background.
    final panelRect = Rect.fromLTWH(
      w * .008,
      h * .012,
      w * .984,
      h * .976,
    );

    final panelShape = RRect.fromRectAndRadius(
      panelRect,
      Radius.circular(w * .035),
    );

    canvas.drawRRect(
      panelShape.shift(Offset(0, h * .018)),
      Paint()
        ..color = const Color(0x33202A55)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          w * .018,
        ),
    );

    canvas.drawRRect(
      panelShape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xDDF7F8FF),
            Color(0xD8E7EAF8),
            Color(0xE2D8DDF0),
          ],
        ).createShader(panelRect),
    );

    canvas.drawRRect(
      panelShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, w * .002)
        ..color = Colors.white.withValues(alpha: .82),
    );

    final s = step;
    final t = clock.value * (s?.duration ?? 1);

    double phase(double from, double length) =>
        length <= 0 ? 1 : ((t - from) / length).clamp(0.0, 1.0).toDouble();

    final boards = s?.boards ?? false;

    final arriveLen = (s != null && s.arrives) ? LotStep.arriveMs * 1.0 : 0.0;

    final arriveP = phase(0, arriveLen);
    final flyP = boards ? phase(arriveLen, LotStep.flyMs * 1.0) : 0.0;

    final leaveP = boards
        ? phase(
            arriveLen + LotStep.flyMs,
            LotStep.leaveMs * 1.0,
          )
        : 0.0;

    final shiftP = boards
        ? phase(
            arriveLen + LotStep.flyMs + LotStep.leaveMs,
            LotStep.shiftMs * 1.0,
          )
        : 0.0;

    final ringH = min(w * .335, h * .62);
    final laneTop = ringH;
    final laneH = h - laneTop;
    final trackW = w * .135;

    final lane = Rect.fromLTRB(
      w * .02,
      laneTop,
      w * .98,
      h,
    );

    // Parking lane foundation.
    final laneShape = RRect.fromRectAndRadius(
      lane.deflate(w * .008),
      Radius.circular(w * .025),
    );

    // Width of the road with its borders, and of the asphalt alone.
    // Both match the mouth of ring_platform_half.png.
    final roadGap = w * .16;
    final roadW = w * .135;

    final sideW = (lane.width - roadGap) / 2;
    final leftN = slots ~/ 2;

    final slotW = sideW / max(1, slots - leftN);
    // Bays stay longer than they are wide, whatever the number of slots.
    final bayW = min(slotW * .86, laneH * .56);
    final bayH = laneH * .92;

    // Size of a vehicle while it drives.
    final busSide = min(slotW * .85, laneH * .62);

    // Size of a parked vehicle: a car sits inside its bay,
    // and only the longest buses stick out a little.
    double parkedSide(int length) {
      final n = length.clamp(1, 4);
      final cell = min(bayH * _parkedFill[n - 1] / n, bayW * .84);
      return cell / _shrink(n);
    }

    double parkedWiden(int length) {
      final cell = parkedSide(length) * _shrink(length.clamp(1, 4));
      final wanted = min(bayH * .44, bayW * .84);
      return (wanted / cell).clamp(1.0, 1.45).toDouble();
    }

    Offset slotCentre(int i) => Offset(
          i < leftN
              ? lane.left + sideW - (leftN - i - .5) * slotW
              : lane.right - sideW + (i - leftN + .5) * slotW,
          lane.center.dy,
        );

    final stop = Offset(w / 2, ringH * 1.02);

    final fromSlot = s != null && s.boards && !s.arrives && s.event.slot >= 0;

    final driveP = fromSlot ? (flyP / .45).clamp(0.0, 1.0).toDouble() : 1.0;

    final getInP =
        fromSlot ? ((flyP - .45) / .55).clamp(0.0, 1.0).toDouble() : flyP;

    var busSlot = 0;

    if (s != null) {
      final free = parked.indexOf(null);

      busSlot =
          s.event.slot >= 0 ? s.event.slot : (free >= 0 ? free : slots ~/ 2);
    }

    final ringRect = Rect.fromLTRB(
      0,
      ringH - min(w * 450 / 1536, ringH * .875),
      w,
      ringH,
    );

    // Apply one subtle perspective correction to the complete platform,
    // road mouth and passenger layer so every passenger remains grounded.
    canvas.save();
    canvas.translate(w / 2, ringH * .52);
    canvas.rotate(-.010);
    canvas.scale(1, .96);
    canvas.translate(-w / 2, -ringH * .52);

    // Scenery behind the passengers.
    _scene(
      canvas,
      Rect.fromLTRB(panelRect.left, panelRect.top, panelRect.right, ringH),
      Radius.circular(w * .035),
    );

    final platform = VehicleSprites.extras['ring_platform_half']?.$1;

    if (platform != null) {
      canvas.drawImageRect(
        platform,
        Rect.fromLTWH(
          0,
          0,
          platform.width.toDouble(),
          platform.height.toDouble(),
        ),
        ringRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }

    Offset onPlatform(Offset p) => Offset(
          ringRect.left + p.dx / 1536 * ringRect.width,
          ringRect.top + p.dy / 450 * ringRect.height,
        );

    final n = _spots.length;
    final groups = <(Offset, int, int)>[];

    for (var j = 0; j <= n; j++) {
      final index = consumed + j;

      if (index >= ring.length) break;
      if (j == 0 && flyP >= 1) continue;

      var pos = max(0.0, j - shiftP);

      if (pos > n - .6) continue;

      pos = min(pos, n - 1.0);

      if (pos > 3 && pos < 4) {
        pos = pos.roundToDouble();
      }

      final a = pos.floor();
      final b = min(a + 1, n - 1);

      groups.add((
        onPlatform(Offset.lerp(_spots[a], _spots[b], pos - a)!),
        j,
        index,
      ));
    }

    groups.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));

    final waited = patience.elapsed.inSeconds;

    for (final (feet, j, index) in groups) {
      final group = ring[index];
      final colour = BoardPainter.colorOf(group.color);

      final r = w * .029 * (.75 + .45 * feet.dy / ringH);

      final pad = Rect.fromCenter(
        center: feet,
        width: r * 4.1,
        height: r * 1.7,
      );

      // Soft coloured passenger group glow.
      canvas.drawOval(
        pad.inflate(r * .12),
        Paint()
          ..color = colour.withValues(alpha: j == 0 ? .16 : .10)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            r * .22,
          ),
      );

      canvas.drawOval(
        pad,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(colour, Colors.white, .76)!.withValues(alpha: .92),
              Color.lerp(colour, Colors.white, .40)!.withValues(alpha: .86),
            ],
          ).createShader(pad),
      );

      canvas.drawOval(
        pad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = j == 0 ? max(2.2, w * .0022) : max(1.2, w * .0012)
          ..color = j == 0 ? Colors.white : colour.withValues(alpha: .82),
      );

      final count = (group.size / 3).ceil();

      final mood =
          j != 0 || s != null ? 0 : (waited >= 14 ? 2 : (waited >= 7 ? 1 : 0));

      final people = <(Offset, double, int)>[];

      for (var i = 0; i < count; i++) {
        var at = feet +
            Offset(
              (i - (count - 1) / 2) * r * 1.25,
              -r * 1.25 + (count == 3 && i == 1 ? r * .45 : 0),
            );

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
        final phase = idle.value * pi * 2;

        final excited = mood > 0 || (j == 0 && flyP > 0);

        final up = excited
            ? sin(phase * 3 + i * 2.1) > 0
            : sin(phase + index * 2.3 + i * 1.9) > .9;

        final hop = excited ? sin(phase * 3 + i * 2.1).abs() : 0.0;

        final passengerFeet = at.translate(0, radius * (1.25 - .3 * hop));

        if (!_passenger(
          canvas,
          passengerFeet,
          radius * 3.8,
          group.color,
          up,
        )) {
          _person(
            canvas,
            at,
            radius,
            colour,
            mood,
            phase + i * 1.7 + index,
            index + i,
          );
        }
      }
    }

    canvas.restore();

    // Next bus indicator.
    if (consumed < ring.length) {
      final id = ring[consumed].color % colourNames.length;

      final colour = BoardPainter.colorOf(ring[consumed].color);

      final name = '${colourNames[id][0].toUpperCase()}'
          '${colourNames[id].substring(1)}';

      final shake = s == null && waited >= 7
          ? sin(idle.value * pi * 16) * (waited >= 14 ? 4 : 2)
          : 0.0;

      final middle = Offset(w / 2 + shake, w * .06);

      final bright = Color.lerp(colour, Colors.white, .2)!;

      final sign = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: middle,
          width: w * .34,
          height: w * .115,
        ),
        Radius.circular(w * .025),
      );

      canvas.drawRRect(
        sign.shift(Offset(0, w * .012)),
        Paint()..color = Colors.black38,
      );

      canvas.drawRRect(
        sign,
        Paint()..color = const Color(0xFF17224A),
      );

      canvas.drawRRect(
        sign,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFC9D3E8),
      );

      _text(
        canvas,
        'Next Bus:',
        middle.translate(0, -w * .032),
        w * .033,
        Colors.white,
      );

      _text(
        canvas,
        String.fromCharCode(Icons.directions_bus_rounded.codePoint),
        middle.translate(-w * .12, w * .022),
        w * .06,
        bright,
        font: Icons.directions_bus_rounded.fontFamily,
      );

      _text(
        canvas,
        name,
        middle.translate(w * .035, w * .022),
        w * .052,
        bright,
      );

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

    // Combo feedback.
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

    // Only the lower deck receives perspective. The passenger platform and
    // all people above it have already been painted and are left untouched.
    _saveParkingPerspective(canvas, w, h, ringH);

    // Parking lane foundation.
    canvas.drawRRect(
      laneShape.shift(Offset(0, laneH * .045)),
      Paint()..color = const Color(0x33252B55),
    );

    canvas.drawRRect(
      laneShape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF9EA6D0),
            Color(0xFF7983B6),
            Color(0xFF626D9F),
          ],
        ).createShader(lane),
    );

    canvas.drawRRect(
      laneShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, w * .002)
        ..color = Colors.white.withValues(alpha: .72),
    );

    // Road and parking bays share exactly the same perspective transform.
    _road(
      canvas,
      w,
      ringRect.bottom - 1,
      laneTop + laneH * .94,
      roadW * 1.055,
    );

    // Side parking structures.
    for (final left in const [true, false]) {
      final area = Rect.fromLTWH(
        left ? lane.left : lane.right - sideW,
        lane.top + laneH * .06,
        sideW,
        laneH * .88,
      );

      final shape = RRect.fromRectAndRadius(
        area,
        Radius.circular(w * .025),
      );

      canvas.drawRRect(
        shape.shift(Offset(0, laneH * .075)),
        Paint()..color = const Color(0x66505A91),
      );

      canvas.drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE5E9FA),
              Color(0xFFB8C1E6),
              Color(0xFF929CCB),
            ],
          ).createShader(area),
      );

      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, w * .0018)
          ..color = Colors.white.withValues(alpha: .8),
      );

    }

    // Individual parking bays.
    for (var i = 0; i < slots; i++) {
      final spot = Rect.fromCenter(
        center: slotCentre(i),
        width: bayW,
        height: bayH,
      );

      final bay = RRect.fromRectAndRadius(
        spot,
        Radius.circular(slotW * .12),
      );

      canvas.drawRRect(
        bay.shift(Offset(0, laneH * .018)),
        Paint()..color = const Color(0x55343B67),
      );

      canvas.drawRRect(
        bay,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF59648F),
              Color(0xFF737EAA),
              Color(0xFF626D99),
            ],
          ).createShader(spot),
      );

      canvas.drawRRect(
        bay,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.4, w * .002)
          ..color = Colors.white.withValues(alpha: .88),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          spot.deflate(slotW * .09),
          Radius.circular(slotW * .09),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, w * .0012)
          ..color = Colors.white.withValues(alpha: .20),
      );

      final colour = parked[i];

      if (colour == null) {
        _text(
          canvas,
          'P',
          slotCentre(i),
          busSide * .45,
          Colors.white70,
        );
        continue;
      }

      if (s != null && s.event.slot == i) continue;

      final length = (lengths[i] ?? 1).clamp(1, 4).toInt();

      _bus(
        canvas,
        colour,
        slotCentre(i),
        parkedSide(length),
        length: length,
        widen: parkedWiden(length),
      );
    }

    // Front kerb: slim, and rounded only at the outer top corner.
    for (final left in const [true, false]) {
      final kerb = Rect.fromLTWH(
        (left ? lane.left : lane.right - sideW) + w * .006,
        lane.top - laneH * .012,
        sideW - w * .012,
        laneH * .058,
      );
      final corner = Radius.circular(laneH * .058);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndCorners(
        kerb,
        topLeft: left ? corner : Radius.zero,
        topRight: left ? Radius.zero : corner,
      ));
      for (var i = 0; i < 9; i++) {
        canvas.drawRect(
          Rect.fromLTWH(kerb.left + i * kerb.width / 9, kerb.top,
              kerb.width / 9 + .5, kerb.height),
          Paint()..color = i.isEven ? const Color(0xFFE53935) : Colors.white,
        );
      }
      canvas.restore();
    }

    if (s == null) {
      canvas.restore();
      return;
    }

    final cells = s.event.length;

    final halt = stop.translate(
      0,
      busSide * (cells * _shrink(cells) - 1) / 2,
    );

    final below = Offset(w / 2, h + busSide * 2);
    final gate = Offset(w / 2, lane.center.dy);

    if (!s.boards) {
      final target = slotCentre(busSlot);
      final v = Curves.easeInOut.transform(arriveP);

      if (v < .5) {
        _bus(
          canvas,
          s.event.color,
          Offset.lerp(below, gate, v * 2)!,
          busSide,
          length: cells,
        );
      } else {
        _bus(
          canvas,
          s.event.color,
          Offset.lerp(gate, target, v * 2 - 1)!,
          busSide + (parkedSide(cells) - busSide) * (v * 2 - 1),
          widen: 1 + (parkedWiden(cells) - 1) * (v * 2 - 1),
          length: cells,
          facing: v >= 1
              ? Direction.up
              : (target.dx < gate.dx ? Direction.left : Direction.right),
        );
      }
    } else if (leaveP > 0) {
      final v = Curves.easeIn.transform(leaveP);

      if (v >= 1) {
        canvas.restore();
        return;
      }

      canvas.saveLayer(
        null,
        Paint()..color = Colors.black.withValues(alpha: 1 - v),
      );

      _bus(
        canvas,
        s.event.color,
        Offset.lerp(halt, Offset(w / 2, ringH * .66), v)!,
        busSide * (1.15 - .55 * v),
        length: cells,
      );

      canvas.restore();
    } else if (fromSlot && driveP < 1) {
      final start = slotCentre(busSlot);
      final v = Curves.easeInOut.transform(driveP);

      if (v < .5) {
        _bus(
          canvas,
          s.event.color,
          Offset.lerp(start, gate, v * 2)!,
          parkedSide(cells) + (busSide - parkedSide(cells)) * v * 2,
          widen: parkedWiden(cells) + (1 - parkedWiden(cells)) * v * 2,
          length: cells,
          facing: start.dx < gate.dx ? Direction.right : Direction.left,
        );
      } else {
        _bus(
          canvas,
          s.event.color,
          Offset.lerp(gate, halt, v * 2 - 1)!,
          busSide * (1 + .15 * (v * 2 - 1)),
          length: cells,
        );
      }
    } else {
      final v = s.arrives ? Curves.easeOut.transform(arriveP) : 1.0;

      _bus(
        canvas,
        s.event.color,
        Offset.lerp(below, halt, v)!,
        busSide * 1.15,
        length: cells,
      );
    }

    canvas.restore();
  }

  /// Length of a parked vehicle (1 to 4 cells) as a share of the bay height.
  static const _parkedFill = [.6, .84, 1.02, 1.12];

  void _scene(Canvas canvas, Rect area, Radius radius) {
    final image = background;
    if (image == null) return;

    // Leave out the white frame around the edge of the picture.
    const edge = 10.0;
    final full = Rect.fromLTRB(
      edge,
      edge,
      image.width - edge,
      image.height - edge,
    );

    // Fill the area without stretching; any extra is cut from the sky.
    final fitted = applyBoxFit(BoxFit.cover, full.size, area.size);
    final source = Alignment.bottomCenter.inscribe(fitted.source, full);

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(area, radius));
    canvas.drawImageRect(
      image,
      source,
      area,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _road(
    Canvas canvas,
    double w,
    double top,
    double bottom,
    double width,
  ) {
    final mid = w / 2;
    final asphalt = Rect.fromLTRB(
      mid - width / 2,
      top,
      mid + width / 2,
      bottom,
    );

    final border = w * .0125;
    final outer = Rect.fromLTRB(
      asphalt.left - border,
      top,
      asphalt.right + border,
      bottom,
    );

    canvas.drawRect(
      outer.shift(Offset(0, w * .012)),
      Paint()..color = const Color(0xFF5E6488),
    );

    canvas.drawRect(outer, Paint()..color = const Color(0xFFDCD3E8));

    // Same colour as the road inside the platform picture.
    canvas.drawRect(asphalt, Paint()..color = const Color(0xFF5A5E70));

    final arrow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * .009
      ..color = Colors.white70;

    for (var i = 0; i < 3; i++) {
      final y = top + (bottom - top) * (.12 + .27 * i);
      final half = w * (.02 + .006 * i);

      canvas.drawPath(
        Path()
          ..moveTo(mid - half, y + half * .7)
          ..lineTo(mid, y)
          ..lineTo(mid + half, y + half * .7),
        arrow,
      );
    }
  }

  void _bus(
    Canvas canvas,
    int colour,
    Offset centre,
    double side, {
    Direction facing = Direction.up,
    int length = 1,
    double widen = 1,
  }) {
    final cell = side * _shrink(length);

    // Stretch across the vehicle only, never along it.
    final upright = facing.dc == 0;
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(upright ? widen : 1, upright ? 1 : widen);
    canvas.translate(-centre.dx, -centre.dy);

    final along = Offset(
      facing.dc.toDouble(),
      facing.dr.toDouble(),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: centre.translate(0, side * .34),
        width: side * .75,
        height: side * .2,
      ),
      Paint()..color = Colors.black26,
    );

    BoardPainter.paintBody(
      canvas,
      Arrow(
        id: 0,
        cell: 0,
        direction: facing,
        colorIndex: colour,
        length: length,
      ),
      centre - Offset(cell / 2, cell / 2) + along * (cell * (length - 1) / 2),
      cell,
    );

    canvas.restore();
  }

  static double _shrink(int length) =>
      const [1.0, .76, .63, .54][length.clamp(1, 4) - 1];

  bool _passenger(
    Canvas canvas,
    Offset feet,
    double height,
    int colour,
    bool up,
  ) {
    final sprite = VehicleSprites.extras[
        'passenger_${colourNames[colour % colourNames.length]}_'
            '${up ? 'cheer' : 'idle'}'];

    if (sprite == null) return false;

    final (image, source) = sprite;

    final width = height * source.width / source.height;

    canvas.drawOval(
      Rect.fromCenter(
        center: feet,
        width: width * .45,
        height: height * .09,
      ),
      Paint()..color = Colors.black26,
    );

    canvas.drawImageRect(
      image,
      source,
      Rect.fromLTWH(
        feet.dx - width / 2,
        feet.dy - height,
        width,
        height,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );

    return true;
  }

  void _person(
    Canvas canvas,
    Offset at,
    double r,
    Color colour,
    int mood,
    double beat,
    int look,
  ) {
    final bob =
        sin(beat * (mood == 2 ? 1.7 : 1.0)) * r * (mood == 2 ? .13 : .055);

    final top = at.translate(0, bob);

    const ink = Color(0xFF30283B);

    final dark = Color.lerp(colour, Colors.black, .22)!;
    final light = Color.lerp(colour, Colors.white, .32)!;
    final skin = _skinFor(look);

    Paint fill(Color c) => Paint()..color = c;

    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    Rect oval(Offset c, double w, double h) => Rect.fromCenter(
          center: c,
          width: r * w,
          height: r * h,
        );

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

    Paint clothingGradient(Rect area) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, colour, dark],
        stops: const [0, .48, 1],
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
        legStart,
        foot,
        stroke(const Color(0xFF394568), .25),
      );

      final shoe = oval(
        foot.translate(side * r * .08, r * .04),
        .56,
        .28,
      );

      canvas.drawOval(
        shoe,
        gradient(const Color(0xFF41445D), shoe),
      );

      canvas.drawLine(
        foot.translate(-r * .12, r * .01),
        foot.translate(r * .12, r * .01),
        stroke(Colors.white.withValues(alpha: .48), .045),
      );
    }

    // Colour-matched jacket.
    final body = RRect.fromRectAndRadius(
      oval(top.translate(0, r * .27), 1.2, .98),
      Radius.circular(r * .34),
    );

    canvas.drawRRect(body, clothingGradient(body.outerRect));

    canvas.drawRRect(
      body,
      stroke(Colors.white.withValues(alpha: .32), .055),
    );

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
      fill(Colors.white.withValues(alpha: .62)),
    );

    // Arms and hands.
    final wave = sin(beat * 3.2) * r * .13;

    for (final side in const [-1.0, 1.0]) {
      final shoulder = top + Offset(side * r * .43, r * .02);

      final hand = mood == 2
          ? top + Offset(side * r * .78, -r * .43 + wave * side)
          : top + Offset(side * r * .78, r * .42);

      canvas.drawLine(
        shoulder,
        hand,
        stroke(dark, .31),
      );

      canvas.drawLine(
        shoulder,
        hand,
        stroke(light.withValues(alpha: .72), .12),
      );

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

    final face = Rect.fromCircle(
      center: head,
      radius: r * .77,
    );

    final hairCap = Rect.fromCircle(
      center: head,
      radius: r * .83,
    );

    // Ears.
    for (final side in const [-1.0, 1.0]) {
      final ear = Rect.fromCircle(
        center: head + Offset(side * r * .72, r * .05),
        radius: r * .16,
      );

      canvas.drawOval(ear, gradient(skin, ear));
    }

    // Face.
    canvas.drawOval(face, gradient(skin, face));

    canvas.drawOval(
      face,
      stroke(const Color(0x663A2632), .045),
    );

    // Hairstyles.
    if (style == 0) {
      canvas.drawArc(
        hairCap,
        pi,
        pi,
        true,
        gradient(hair, hairCap),
      );
    } else if (style == 1) {
      final sideHair = Path()
        ..moveTo(head.dx - r * .78, head.dy - r * .1)
        ..quadraticBezierTo(
          head.dx - r * .8,
          head.dy - r * .9,
          head.dx + r * .1,
          head.dy - r * .8,
        )
        ..quadraticBezierTo(
          head.dx + r * .9,
          head.dy - r * .65,
          head.dx + r * .78,
          head.dy + r * .55,
        )
        ..quadraticBezierTo(
          head.dx + r * .48,
          head.dy + r * .15,
          head.dx + r * .48,
          head.dy - r * .25,
        )
        ..quadraticBezierTo(
          head.dx,
          head.dy - r * .5,
          head.dx - r * .78,
          head.dy - r * .1,
        )
        ..close();

      canvas.drawPath(
        sideHair,
        gradient(hair, hairCap),
      );
    } else if (style == 2) {
      for (final side in const [-1.0, 1.0]) {
        final bun = Rect.fromCircle(
          center: head + Offset(side * r * .62, -r * .55),
          radius: r * .27,
        );

        canvas.drawCircle(
          bun.center,
          bun.width / 2,
          gradient(hair, bun),
        );
      }

      canvas.drawArc(
        hairCap,
        pi,
        pi,
        true,
        gradient(hair, hairCap),
      );
    } else {
      final cap = Rect.fromCenter(
        center: head.translate(0, -r * .45),
        width: r * 1.65,
        height: r * .65,
      );

      canvas.drawOval(
        cap,
        gradient(hair, cap),
      );

      canvas.drawLine(
        head.translate(-r * .8, -r * .2),
        head.translate(r * .8, -r * .2),
        stroke(Color.lerp(hair, Colors.white, .25)!, .09),
      );
    }

    // Front fringe.
    final fringe = Path()
      ..moveTo(head.dx - r * .78, head.dy - r * .08)
      ..quadraticBezierTo(
        head.dx - r * .48,
        head.dy - r * .86,
        head.dx + r * .12,
        head.dy - r * .72,
      )
      ..quadraticBezierTo(
        head.dx + r * .72,
        head.dy - r * .62,
        head.dx + r * .78,
        head.dy - r * .08,
      )
      ..quadraticBezierTo(
        head.dx + r * .28,
        head.dy - r * .36,
        head.dx - r * .05,
        head.dy - r * .25,
      )
      ..quadraticBezierTo(
        head.dx - r * .42,
        head.dy - r * .08,
        head.dx - r * .78,
        head.dy - r * .08,
      )
      ..close();

    canvas.drawPath(
      fringe,
      gradient(hair, hairCap),
    );

    canvas.drawCircle(
      head.translate(-r * .25, -r * .36),
      r * .12,
      fill(Colors.white.withValues(alpha: .38)),
    );

    // Eyes, eyebrows and expressions.
    final blink = mood == 0 && sin(beat * .7) > .975;

    for (final side in const [-1.0, 1.0]) {
      final eye = head + Offset(side * r * .27, r * .12);

      final browStart = eye.translate(-r * .10, -r * .17);
      final browEnd = eye.translate(r * .10, -r * .19);

      canvas.drawLine(
        browStart,
        browEnd,
        stroke(hair, .075),
      );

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
          fill(Colors.white),
        );
      }

      canvas.drawOval(
        oval(
          head + Offset(side * r * .48, r * .34),
          .22,
          .105,
        ),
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
      canvas.drawOval(
        oval(mouth, .15, .18),
        fill(ink),
      );
    }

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
    // One consistent skin tone for all fallback passengers.
    return const Color(0xFFE8B58E);
  }

  void _text(
    Canvas canvas,
    String value,
    Offset centre,
    double size,
    Color colour, {
    String? font,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: colour,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      centre - Offset(painter.width / 2, painter.height / 2),
    );

    painter.dispose();
  }

  @override
  bool shouldRepaint(ParkingPainter oldDelegate) => true;
}