import '../models/arrow.dart';
import '../models/board_state.dart';

enum MoveOutcome { exited, cracked, blocked, locked, parkingFull, ignored }

class MoveResult {
  const MoveResult(this.outcome, this.board, [this.arrow]);
  final MoveOutcome outcome;
  final BoardState board;
  final Arrow? arrow;
}

/// Pure, deterministic rules. The solver uses the same code as the game.
class GameEngine {
  const GameEngine();

  /// Checks the road from the vehicle's head to the edge of the board.
  bool isPathClear(BoardState board, Arrow arrow) {
    var row = arrow.cell ~/ board.columns + arrow.direction.dr;
    var col = arrow.cell % board.columns + arrow.direction.dc;
    while (row >= 0 && row < board.rows && col >= 0 && col < board.columns) {
      final cell = row * board.columns + col;
      if (board.walls.contains(cell) || board.occupant(cell) != null) {
        return false;
      }
      row += arrow.direction.dr;
      col += arrow.direction.dc;
    }
    return true;
  }

  bool isLocked(BoardState board, Arrow arrow) {
    if (arrow.type == ArrowType.locked) {
      return board.cleared < arrow.unlockAfter;
    }
    if (arrow.type == ArrowType.chain) {
      return board.arrows.values.any((a) => a.id == arrow.needsId);
    }
    return false;
  }

  /// [cell] may be any cell of the vehicle.
  MoveResult tap(BoardState board, int cell) {
    final arrow = board.occupant(cell);
    if (arrow == null) return MoveResult(MoveOutcome.ignored, board);
    if (arrow.iced) {
      final next = board.withArrows([
        for (final a in board.arrows.values)
          a.cell == arrow.cell ? a.copyWith(iced: false) : a,
      ]);
      return MoveResult(MoveOutcome.cracked, next, arrow);
    }
    if (isLocked(board, arrow)) {
      return MoveResult(MoveOutcome.locked, board, arrow);
    }
    if (!isPathClear(board, arrow)) {
      return MoveResult(MoveOutcome.blocked, board, arrow);
    }
    return MoveResult(MoveOutcome.exited, _exit(board, arrow), arrow);
  }

  BoardState _exit(BoardState board, Arrow gone) {
    final neighbours = <int>{};
    if (gone.type == ArrowType.bomb) {
      final row = gone.cell ~/ board.columns;
      final col = gone.cell % board.columns;
      for (final d in Direction.values) {
        final r = row + d.dr;
        final c = col + d.dc;
        if (r >= 0 && r < board.rows && c >= 0 && c < board.columns) {
          neighbours.add(r * board.columns + c);
        }
      }
    }
    final next = <Arrow>[];
    for (var a in board.arrows.values) {
      if (a.cell == gone.cell) continue;
      // Only cars turn, so a long vehicle never changes the cells it fills.
      if (a.type == ArrowType.switcher) {
        a = a.copyWith(direction: a.direction.clockwise);
      }
      if (neighbours.contains(a.cell) && a.length == 1) {
        a = a.copyWith(direction: a.direction.clockwise);
      }
      next.add(a);
    }
    return board.withArrows(next);
  }

  /// Head cells where a tap makes progress.
  List<int> validMoves(BoardState board) => [
        for (final a in board.arrows.values)
          if (a.iced || (!isLocked(board, a) && isPathClear(board, a))) a.cell,
      ];
}
