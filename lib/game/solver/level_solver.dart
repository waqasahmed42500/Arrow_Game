import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';

/// Searches for a way to clear a board under the full rules: the road, the
/// passenger ring and the parking slots.
class LevelSolver {
  LevelSolver({this.nodeLimit = 5000});

  final int nodeLimit;
  static const _engine = GameEngine();
  final Set<String> _dead = {};
  List<RingGroup> _ring = const [];
  int _nodes = 0;

  /// True if the last search gave up, so a null result proves nothing.
  bool get gaveUp => _nodes > nodeLimit;

  /// Cells to tap, in order (null if none found). [waiting] holds the colours
  /// now parked and [slots] is the size of the parking lot.
  List<int>? solve(
    BoardState board, {
    List<RingGroup> ring = const [],
    int consumed = 0,
    List<int> waiting = const [],
    int slots = 0,
  }) {
    _dead.clear();
    _nodes = 0;
    _ring = ring;
    final path = <int>[];
    return _search(board, consumed, waiting, slots, path) ? path : null;
  }

  bool _search(BoardState board, int consumed, List<int> waiting, int slots,
      List<int> path) {
    if (board.isCleared) return true;
    if (++_nodes > nodeLimit) return false;
    final parked = [...waiting]..sort();
    final vehicles = [
      for (final a in board.arrows.values)
        '${a.cell}.${a.direction.index}.${a.iced ? 1 : 0}'
    ]..sort();
    final key = '$consumed|${parked.join(',')}|${vehicles.join(',')}';
    if (_dead.contains(key)) return false;

    final front = consumed < _ring.length ? _ring[consumed].color : null;
    var moves = _engine.validMoves(board);
    // Breaking ice never hurts, so do it first.
    final iced = moves.where((c) => board.arrows[c]!.iced);
    if (iced.isNotEmpty) {
      moves = [iced.first];
    } else if (_ring.isNotEmpty) {
      // Try the colours the ring will want soonest.
      int wait(int cell) {
        final color = board.arrows[cell]!.colorIndex;
        final i = _ring.indexWhere((g) => g.color == color, consumed);
        return i < 0 ? _ring.length : i - consumed;
      }

      final order = {for (final c in moves) c: wait(c)};
      moves.sort((a, b) => order[a]!.compareTo(order[b]!));
    }

    for (final cell in moves) {
      final arrow = board.arrows[cell]!;
      var nextConsumed = consumed;
      var nextWaiting = waiting;
      if (!arrow.iced && _ring.isNotEmpty) {
        if (arrow.colorIndex == front) {
          nextConsumed++;
        } else if (waiting.length < slots) {
          nextWaiting = [...waiting, arrow.colorIndex];
        } else {
          continue;
        }
        nextWaiting = [...nextWaiting];
        while (nextConsumed < _ring.length &&
            nextWaiting.remove(_ring[nextConsumed].color)) {
          nextConsumed++;
        }
      }
      path.add(cell);
      if (_search(_engine.tap(board, cell).board, nextConsumed, nextWaiting,
          slots, path)) {
        return true;
      }
      path.removeLast();
      if (gaveUp) return false;
    }
    _dead.add(key);
    return false;
  }
}
