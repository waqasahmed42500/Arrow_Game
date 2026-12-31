
import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';

/// Searches for a complete victory under the real board and parking rules.
///
/// A successful result must:
/// - Clear every vehicle from the board.
/// - Consume every passenger group in ring order.
/// - Leave no parked buses behind.
class LevelSolver {
  LevelSolver({this.nodeLimit = 5000});

  final int nodeLimit;

  static const _engine = GameEngine();

  final Set<String> _dead = {};

  List<RingGroup> _ring = const [];

  int _nodes = 0;

  /// True when the search exceeded its allowed node budget.
  ///
  /// A null solution with gaveUp == true is inconclusive, not proof
  /// that the level is impossible.
  bool get gaveUp => _nodes > nodeLimit;

  /// Returns the sequence of vehicle head cells to tap.
  ///
  /// [waiting] contains the colours currently occupying parking slots.
  /// [consumed] is the number of passenger groups already boarded.
  ///
  /// When no ring is supplied, only board clearance is required.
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

    if (nodeLimit <= 0 || consumed < 0 || slots < 0) {
      return null;
    }

    if (consumed > ring.length) {
      return null;
    }

    if (waiting.length > slots) {
      return null;
    }

    if (ring.isEmpty && waiting.isNotEmpty) {
      return null;
    }

    final path = <int>[];

    final success = _search(
      board,
      consumed,
      List<int>.of(waiting),
      slots,
      path,
    );

    return success ? List<int>.unmodifiable(path) : null;
  }

  bool _isComplete(
    BoardState board,
    int consumed,
    List<int> waiting,
  ) {
    if (!board.isCleared) return false;

    if (_ring.isEmpty) {
      return waiting.isEmpty;
    }

    return consumed == _ring.length && waiting.isEmpty;
  }

  bool _search(
    BoardState board,
    int consumed,
    List<int> waiting,
    int slots,
    List<int> path,
  ) {
    if (_isComplete(board, consumed, waiting)) {
      return true;
    }

    if (++_nodes > nodeLimit) {
      return false;
    }

    final key = _stateKey(
      board,
      consumed,
      waiting,
      slots,
    );

    if (_dead.contains(key)) {
      return false;
    }

    var moves = _engine.validMoves(board);

    if (moves.isEmpty) {
      _dead.add(key);
      return false;
    }

    // Cracking ice does not move a bus or affect passenger boarding.
    // Prioritize it because it can unlock a future exit.
    final icedMoves = moves.where(
      (cell) => board.arrows[cell]!.iced,
    );

    if (icedMoves.isNotEmpty) {
      moves = icedMoves.toList();
    } else if (_ring.isNotEmpty) {
      // Prefer buses that can serve the next passenger groups.
      moves.sort((a, b) {
        final aPriority = _ringDistance(
          board.arrows[a]!.colorIndex,
          consumed,
        );

        final bPriority = _ringDistance(
          board.arrows[b]!.colorIndex,
          consumed,
        );

        return aPriority.compareTo(bPriority);
      });
    }

    for (final cell in moves) {
      final arrow = board.arrows[cell];

      if (arrow == null) continue;

      final result = _engine.tap(board, cell);

      if (result.outcome != MoveOutcome.exited &&
          result.outcome != MoveOutcome.cracked) {
        continue;
      }

      var nextConsumed = consumed;
      var nextWaiting = List<int>.of(waiting);

      if (result.outcome == MoveOutcome.exited &&
          _ring.isNotEmpty) {
        final settled = _settle(
          arrow.colorIndex,
          nextConsumed,
          nextWaiting,
          slots,
        );

        if (settled == null) {
          continue;
        }

        nextConsumed = settled.$1;
        nextWaiting = settled.$2;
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

      if (gaveUp) {
        return false;
      }
    }

    _dead.add(key);
    return false;
  }

  /// Applies the same parking and boarding rules as GameController._settle.
  ///
  /// Returns null when a bus cannot leave because the parking lot is full.
  (int, List<int>)? _settle(
    int color,
    int consumed,
    List<int> waiting,
    int slots,
  ) {
    final nextWaiting = List<int>.of(waiting);

    if (consumed < _ring.length &&
        _ring[consumed].color == color) {
      consumed++;
    } else {
      if (nextWaiting.length >= slots) {
        return null;
      }

      nextWaiting.add(color);
    }

    // Automatically board parked buses whenever their colour reaches
    // the front of the passenger ring.
    while (consumed < _ring.length) {
      final wantedColor = _ring[consumed].color;
      final parkedIndex = nextWaiting.indexOf(wantedColor);

      if (parkedIndex < 0) {
        break;
      }

      nextWaiting.removeAt(parkedIndex);
      consumed++;
    }

    return (consumed, nextWaiting);
  }

  int _ringDistance(int color, int consumed) {
    for (var i = consumed; i < _ring.length; i++) {
      if (_ring[i].color == color) {
        return i - consumed;
      }
    }

    return _ring.length + 1;
  }

  /// Builds a complete state key.
  ///
  /// Vehicle type, colour, length, lock and chain data are included.
  /// Omitting these could cause the solver to incorrectly reuse a
  /// failed state for a different special-vehicle configuration.
  String _stateKey(
    BoardState board,
    int consumed,
    List<int> waiting,
    int slots,
  ) {
    final parked = List<int>.of(waiting)..sort();

    final vehicles = [
      for (final arrow in board.arrows.values)
        [
          arrow.id,
          arrow.cell,
          arrow.direction.index,
          arrow.type.index,
          arrow.colorIndex,
          arrow.length,
          arrow.iced ? 1 : 0,
          arrow.unlockAfter,
          arrow.needsId ?? -1,
        ].join('.'),
    ]..sort();

    return [
      consumed,
      slots,
      parked.join(','),
      vehicles.join('|'),
    ].join('#');
  }
}
