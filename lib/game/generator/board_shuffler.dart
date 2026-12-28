import 'dart:math';

import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import 'level_composer.dart';

/// Gives the remaining vehicles new directions that are still solvable.
/// Every vehicle keeps the cells it covers; long ones may only reverse.
class BoardShuffler {
  const BoardShuffler();
  static const _engine = GameEngine();

  BoardState? shuffle(BoardState board, Random random) {
    var rest = board;
    final order = <PlannedArrow>[];
    while (!rest.isCleared) {
      final options = <(Arrow, PlannedArrow)>[];
      for (final a in rest.arrows.values) {
        if (_engine.isLocked(rest, a)) continue;
        for (final d in Direction.values) {
          final turned = a.facing(d, board.columns);
          if (turned != null && _engine.isPathClear(rest, turned)) {
            options.add((a, PlannedArrow(turned, d)));
          }
        }
      }
      if (options.isEmpty) return null;
      final (original, plan) = options[random.nextInt(options.length)];
      order.add(plan);
      rest = rest
          .withArrows(rest.arrows.values.where((a) => a.cell != original.cell));
    }
    return board.withArrows(compose(order, board.columns));
  }
}
