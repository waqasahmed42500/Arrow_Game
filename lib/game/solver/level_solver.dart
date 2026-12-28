import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';

/// Returns the cells to tap, in order, to clear a board (null if none found).
class LevelSolver {
  LevelSolver({this.nodeLimit = 5000});

  final int nodeLimit;
  static const _engine = GameEngine();
  final Set<String> _seen = {};

  List<int>? solve(BoardState board) {
    _seen.clear();
    final path = <int>[];
    return _search(board, path) ? path : null;
  }

  bool _search(BoardState board, List<int> path) {
    if (board.isCleared) return true;
    // Without rotating arrows any valid move is safe, so never backtrack.
    final monotonic = board.arrows.values.every(
        (a) => a.type != ArrowType.switcher && a.type != ArrowType.bomb);
    if (!monotonic) {
      if (_seen.length >= nodeLimit) return false;
      final key = board.arrows.values
          .map((a) => '${a.cell}.${a.direction.index}.${a.iced ? 1 : 0}')
          .join(',');
      if (!_seen.add(key)) return false;
    }
    var moves = _engine.validMoves(board);
    // Breaking ice never hurts, so do it first.
    final iced = moves.where((c) => board.arrows[c]!.iced).toList();
    if (iced.isNotEmpty) moves = [iced.first];
    for (final cell in moves) {
      path.add(cell);
      if (_search(_engine.tap(board, cell).board, path)) return true;
      path.removeLast();
      if (monotonic) break;
    }
    return false;
  }
}
