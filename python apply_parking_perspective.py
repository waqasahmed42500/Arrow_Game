from pathlib import Path

TARGET = Path('lib/game/painter/parking_painter.dart')
if not TARGET.exists():
    raise SystemExit('Run this script from the Arrow_Game project root.')

source = TARGET.read_text(encoding='utf-8')

def replace_once(old: str, new: str, label: str) -> None:
    global source
    count = source.count(old)
    if count != 1:
        raise SystemExit(f'{label}: expected exactly one match, found {count}. No file was changed.')
    source = source.replace(old, new, 1)

replace_once(
    "import 'dart:math';\nimport 'dart:ui' as ui;",
    "import 'dart:math';\nimport 'dart:typed_data';\nimport 'dart:ui' as ui;",
    'typed-data import',
)

replace_once(
'''  static const colourNames = [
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

  // Passenger foot anchors follow the platform depth:
''',
'''  static const colourNames = [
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
  static const double _perspectiveDepth = .075;
  static const double _parkingAngle = -.010;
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
    final dx = projected.dx - w / 2;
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
    canvas.scale(1, _parkingScaleY);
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
''',
    'perspective helpers',
)

replace_once(
'''    return Offset(
        i < leftN
            ? left + sideW - (leftN - i - .5) * slotW
            : right - sideW + (i - leftN + .5) * slotW,
        (top + h) / 2);
''',
'''    final point = Offset(
      i < leftN
          ? left + sideW - (leftN - i - .5) * slotW
          : right - sideW + (i - leftN + .5) * slotW,
      (top + h) / 2,
    );
    return _parkingPerspectivePoint(Size(w, h), point);
''',
    'slotSpot perspective alignment',
)

replace_once(
'''    canvas.drawRRect(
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

''',
    '',
    'move lane foundation into perspective layer',
)

replace_once(
'''    // The road starts where the platform picture ends.
    _road(
      canvas,
      w,
      ringRect.bottom - 1,
      laneTop + laneH * .94,
      roadW,
    );

''',
    '',
    'move road into perspective layer',
)

replace_once(
'''    // Side parking structures.
''',
'''    // Only the lower deck receives perspective. The passenger platform and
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
      roadW,
    );

    // Side parking structures.
''',
    'insert lower deck perspective painter',
)

replace_once(
'''    if (s == null) return;

    final cells = s.event.length;
''',
'''    if (s == null) {
      canvas.restore();
      return;
    }

    final cells = s.event.length;
''',
    'balanced canvas restore for idle frame',
)

replace_once(
'''      if (v >= 1) return;

      canvas.saveLayer(
''',
'''      if (v >= 1) {
        canvas.restore();
        return;
      }

      canvas.saveLayer(
''',
    'balanced canvas restore for completed leave animation',
)

replace_once(
'''      _bus(
        canvas,
        s.event.color,
        Offset.lerp(below, halt, v)!,
        busSide * 1.15,
        length: cells,
      );
    }
  }

  /// Length of a parked vehicle (1 to 4 cells) as a share of the bay height.
''',
'''      _bus(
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
''',
    'restore perspective canvas after car animation',
)

TARGET.write_text(source, encoding='utf-8')
print(f'Updated {TARGET}')
print('Passenger/platform drawing preserved; lower road, bays, parked cars and animated cars now share a subtle forward perspective.')
print('ParkingPainter.slotSpot was aligned with the same transform for the police escort overlay.')
