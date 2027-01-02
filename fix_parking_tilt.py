from pathlib import Path

TARGET = Path('lib/game/painter/parking_painter.dart')
if not TARGET.exists():
    raise SystemExit('Run this script from the project root (the aror_game folder).')

source = TARGET.read_text(encoding='utf-8')

# (old text, new text, what it does)
CHANGES = [
    ('_perspectiveDepth = .075;', '_perspectiveDepth = .045;', 'softer tilt'),
    ('_parkingAngle = -.010;', '_parkingAngle = 0.0;', 'no slant'),
    ('canvas.scale(1, _parkingScaleY);',
     'canvas.scale(.95, _parkingScaleY);', 'narrower lane, so nothing is cut'),
    ('final dx = projected.dx - w / 2;',
     'final dx = (projected.dx - w / 2) * .95;', 'police overlay stays aligned'),
]

# Check everything first, so the file is never left half changed.
for old, new, label in CHANGES:
    if source.count(old) != 1:
        raise SystemExit(
            f'{label}: expected one match, found {source.count(old)}. '
            'No file was changed.')

backup = TARGET.with_name('parking_painter.dart.bak')
backup.write_text(source, encoding='utf-8')

for old, new, label in CHANGES:
    source = source.replace(old, new, 1)
    print('Done:', label)

TARGET.write_text(source, encoding='utf-8')
print(f'Updated {TARGET}. The old file is saved as {backup}.')