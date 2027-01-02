from pathlib import Path

TARGET = Path('lib/screens/gameplay/police_helper.dart')
if not TARGET.exists():
    raise SystemExit('Run this script from the project root (the aror_game folder).')

source = TARGET.read_text(encoding='utf-8')

# (old text, new text, what it does)
CHANGES = [
    ("    setState(() => _working = true);\n"
     "    AudioService.instance.speak('help_done');\n",
     "    setState(() => _working = true);\n",
     'no voice before the work starts'),
    ("    if (widget.game.callPolice()) {\n",
     "    final buses = widget.game.parked.where((p) => p != null).length;\n"
     "    final sent = widget.game.callPolice();\n"
     "    if (sent) {\n",
     'count the parked buses'),
    ("    // Stay while the buses drive away.\n"
     "    await Future<void>.delayed(const Duration(milliseconds: 2500));\n"
     "    if (!mounted) return;\n",
     "    // Stay until the last bus has left: the first takes 1.4 s, and each\n"
     "    // one waiting behind it plays at double speed.\n"
     "    await Future<void>.delayed(\n"
     "        Duration(milliseconds: 1600 + 700 * (buses > 0 ? buses - 1 : 0)));\n"
     "    if (!mounted) return;\n"
     "    // If this finished the level, the winning voice speaks instead.\n"
     "    if (sent && widget.game.status == GameStatus.playing) {\n"
     "      AudioService.instance.speak('help_done');\n"
     "    }\n",
     'voice after the last bus'),
]

# Check everything first, so the file is never left half changed.
for old, new, label in CHANGES:
    if source.count(old) != 1:
        raise SystemExit(
            f'{label}: expected one match, found {source.count(old)}. '
            'No file was changed.')

backup = TARGET.with_name('police_helper.dart.bak')
backup.write_text(source, encoding='utf-8')

for old, new, label in CHANGES:
    source = source.replace(old, new, 1)
    print('Done:', label)

TARGET.write_text(source, encoding='utf-8')
print(f'Updated {TARGET}. The old file is saved as {backup}.')