import '../models/arrow.dart';
import '../models/board_state.dart';

const _layouts = [
  ['....', '.>>.', '....', '....'],
  ['.^..', '.>>.', '...v', '....'],
  ['..v.', '>>..', '..<.', '....'],
  ['>>v.', '..v.', 'v.<.', '....'],
  // Level 5 is the first real puzzle: only two cars are free at each step.
  ['>v.v^', 'v.>>^', '.v^.v', 'v<<<<', '>>>v.'],
];

const _symbols = {
  '^': Direction.up,
  '>': Direction.right,
  'v': Direction.down,
  '<': Direction.left,
};

/// Handcrafted levels 1 to 5.
BoardState tutorialLevel(int level) {
  final layout = _layouts[level - 1];
  final text = layout.join();
  return BoardState(rows: layout.length, columns: layout.first.length, arrows: [
    for (var i = 0; i < text.length; i++)
      if (_symbols.containsKey(text[i]))
        Arrow(
            id: i, cell: i, direction: _symbols[text[i]]!, colorIndex: i % 8),
  ]);
}
