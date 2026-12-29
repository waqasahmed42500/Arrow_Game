import '../models/arrow.dart';
import '../models/board_state.dart';

const _layouts = [
  ['....', '.>>.', '....', '....'],
  ['.^..', '.>>.', '...v', '....'],
  ['..v.', '>>..', '..<.', '....'],
  ['>>v.', '..v.', 'v.<.', '....'],
];

const _symbols = {
  '^': Direction.up,
  '>': Direction.right,
  'v': Direction.down,
  '<': Direction.left,
};

/// Level 5 is the first real puzzle, on a 6 x 6 board with two buses and a
/// minibus among the cars: (front cell, direction, length).
const _levelFive = [
  (27, Direction.left, 3),
  (13, Direction.down, 3),
  (21, Direction.down, 2),
  (24, Direction.up, 1),
  (0, Direction.left, 1),
  (32, Direction.left, 1),
  (26, Direction.down, 1),
  (5, Direction.down, 1),
  (22, Direction.up, 1),
  (17, Direction.down, 1),
  (20, Direction.right, 1),
  (31, Direction.left, 1),
  (2, Direction.down, 1),
  (16, Direction.up, 1),
  (10, Direction.right, 1),
  (8, Direction.left, 1),
  (30, Direction.up, 1),
  (25, Direction.down, 1),
];

/// Handcrafted levels 1 to 5.
BoardState tutorialLevel(int level) {
  if (level == 5) {
    return BoardState(rows: 6, columns: 6, arrows: [
      for (var i = 0; i < _levelFive.length; i++)
        Arrow(
          id: i,
          cell: _levelFive[i].$1,
          direction: _levelFive[i].$2,
          length: _levelFive[i].$3,
          colorIndex: i % 8,
        ),
    ]);
  }
  final layout = _layouts[level - 1];
  final text = layout.join();
  return BoardState(rows: layout.length, columns: layout.first.length, arrows: [
    for (var i = 0; i < text.length; i++)
      if (_symbols.containsKey(text[i]))
        Arrow(
            id: i, cell: i, direction: _symbols[text[i]]!, colorIndex: i % 8),
  ]);
}