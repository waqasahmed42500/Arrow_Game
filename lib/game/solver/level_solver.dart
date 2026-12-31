import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';

/// Searches for a complete level victory using the same board rules as play.
/// A cleared road alone is not enough: every passenger must board and every
/// parked bus must leave the lot.
class LevelSolver {
  LevelSolver({this.nodeLimit = 5000});

  final int nodeLimit;
  static const _engine = GameEngine();

  final Set<String> _dead = {};
  List<RingGroup> _ring = const [];
  int _nodes = 0;

  /// True when the search exceeded its budget. A null result in this case
  /// means "not proven", never "unsolvable".
  bool get gaveUp => _nodes > nodeLimit;

  /// Returns the tap sequence for a complete victory, or null if none was
  /// found within the search budget.
  ///
  /// [waiting] contains the colours already parked. Repeated colours are
  /// intentionally retained because they represent separate buses.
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

    if (consumed < 0 || consumed > ring.length || waiting.length > slots) {
      return null;
    }

    final path = <int>[];
    return _search(board, consumed, List.of(waiting), slots, path)
        ? List<int>.unmodifiable(path)
        : null;
  }

  bool _isComplete(
    BoardState board,
    int consumed,
    List<int> waiting,
  ) {
    if (!board.isCleared) return false;
    if (_ring.isEmpty) return waiting.isEmpty;
    return consumed == _ring.length && waiting.isEmpty;
  }

  String _stateKey(
    BoardState board,
    int consumed,
    List<int> waiting,
  ) {
    final parked = [...waiting]..sort();
    final vehicles = [
      for (final a in board.arrows.values)
        [
          a.id,
          a.cell,
          a.direction.index,
          a.type.index,
          a.unlockAfter,
          a.needsId ?? -1,
          a.iced ? 1 : 0,
          a.colorIndex,
          a.length,
        ].join('.')
    ]..sort();

    return '\${consumed}|\${parked.join(',')}|\${vehicles.join(';')}';
  }

  bool _search(
    BoardState board,
    int consumed,
    List<int> waiting,
    int slots,
    List<int> path,
  ) {
    if (_isComplete(board, consumed, waiting)) return true;
    if (board.isCleared) return false;

    _nodes++;
    if (_nodes > nodeLimit) return false;

    final key = _stateKey(board, consumed, waiting);
    if (_dead.contains(key)) return false;

    final moves = _engine.validMoves(board);
    if (moves.isEmpty) {
      _dead.add(key);
      return false;
    }

    // Cracking ice is a required, non-destructive action. Prioritize it so
    // the search explores the exact two-tap behaviour used by the controller.
    // Explore every legal move. Ice taps are prioritized, not forced:
    // another exit may rotate a switcher or bomb neighbour and change the
    // eventual solution, so pruning non-ice moves would be unsound.
    moves.sort((a, b) {
      final aIced = board.arrows[a]!.iced;
      final bIced = board.arrows[b]!.iced;
      if (aIced == bIced) return 0;
      return aIced ? -1 : 1;
    });

    if (_ring.isNotEmpty) {
      int priority(int cell) {
        final color = board.arrows[cell]!.colorIndex;
        final index = _ring.indexWhere(
          (group) => group.color == color,
          consumed,
        );
        return index < 0 ? _ring.length : index - consumed;
      }

      final priorities = {for (final cell in moves) cell: priority(cell)};
      moves.sort((a, b) {
        final aIced = board.arrows[a]!.iced;
        final bIced = board.arrows[b]!.iced;
        if (aIced != bIced) return aIced ? -1 : 1;
        return priorities[a]!.compareTo(priorities[b]!);
      });
    }

    for (final cell in moves) {
      final arrow = board.arrows[cell]!;
      final result = _engine.tap(board, cell);

      if (result.outcome != MoveOutcome.exited &&
          result.outcome != MoveOutcome.cracked) {
        continue;
      }

      var nextConsumed = consumed;
      var nextWaiting = List<int>.of(waiting);

      // An ice tap only cracks the ice. The bus has not left and cannot
      // board or occupy a parking space until its next successful tap.
      if (result.outcome == MoveOutcome.exited && _ring.isNotEmpty) {
        final frontColor = nextConsumed < _ring.length
            ? _ring[nextConsumed].color
            : null;

        if (arrow.colorIndex == frontColor) {
          nextConsumed++;
        } else {
          if (nextWaiting.length >= slots) continue;
          nextWaiting.add(arrow.colorIndex);
        }

        // Match any buses already waiting whose colours have reached
        // the front, following the same FIFO passenger-ring rule.
        while (nextConsumed < _ring.length) {
          final match = nextWaiting.indexOf(_ring[nextConsumed].color);
          if (match < 0) break;
          nextWaiting.removeAt(match);
          nextConsumed++;
        }
      }

      path.add(cell);

      if (_search(
        result.board,
        nextConsumed,
        nextWaiting,
        slots,
        path,
      )) {
        return true;
      }

      path.removeLast();

      if (gaveUp) return false;
    }

    _dead.add(key);
    return false;
  }
}
