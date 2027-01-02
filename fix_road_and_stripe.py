from pathlib import Path

TARGET = Path('lib/game/painter/parking_painter.dart')
if not TARGET.exists():
    raise SystemExit('Run this script from the project root (the aror_game folder).')

source = TARGET.read_text(encoding='utf-8')

if '// Front kerb' in source:
    raise SystemExit('This fix is already in the file. Nothing to do.')

# The red and white kerb, drawn after the bays so that it sits in front.
KERB = '''    // Front kerb: drawn after the bays, so it lies over them.
    for (final left in const [true, false]) {
      final kerb = Rect.fromLTWH(
        (left ? lane.left : lane.right - sideW) + w * .006,
        lane.top + laneH * .035,
        sideW - w * .012,
        laneH * .105,
      );
      final shape = RRect.fromRectAndRadius(kerb, Radius.circular(laneH * .05));
      canvas.drawRRect(
        shape.shift(Offset(0, laneH * .035)),
        Paint()..color = const Color(0x66252B55),
      );
      canvas.save();
      canvas.clipRRect(shape);
      for (var i = 0; i < 9; i++) {
        canvas.drawRect(
          Rect.fromLTWH(kerb.left + i * kerb.width / 9, kerb.top,
              kerb.width / 9 + .5, kerb.height),
          Paint()..color = i.isEven ? const Color(0xFFE53935) : Colors.white,
        );
      }
      canvas.restore();
    }

'''

# (old text, new text, what it does)
CHANGES = [
    ('laneTop + laneH * .94,\n      roadW,\n',
     'laneTop + laneH * .94,\n      roadW * 1.055,\n',
     'road now lines up with the platform road'),
    ('    if (s == null) {\n      canvas.restore();',
     KERB + '    if (s == null) {\n      canvas.restore();',
     'red and white kerb moved to the front'),
]

# Check everything first, so the file is never left half changed.
for old, new, label in CHANGES:
    if source.count(old) != 1:
        raise SystemExit(
            f'{label}: expected one match, found {source.count(old)}. '
            'No file was changed.')

backup = TARGET.with_name('parking_painter.dart.bak2')
backup.write_text(source, encoding='utf-8')

for old, new, label in CHANGES:
    source = source.replace(old, new, 1)
    print('Done:', label)

TARGET.write_text(source, encoding='utf-8')
print(f'Updated {TARGET}. The old file is saved as {backup}.')