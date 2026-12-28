import '../lib/game/controllers/game_controller.dart';
import '../lib/game/logic/game_engine.dart';
import '../lib/game/models/arrow.dart';
import '../lib/game/models/board_state.dart';
import 'package:flutter_test/flutter_test.dart';

BoardState row(List<Arrow> arrows) =>
    BoardState(rows: 1, columns: 3, arrows: arrows);

void main() {
  const a = Arrow(id: 1, cell: 0, direction: Direction.right);
  const b = Arrow(id: 2, cell: 1, direction: Direction.right);

  test('blocked arrow costs a heart, then board clears', () {
    final game = GameController(row([a, b]));
    expect(game.tap(0), MoveOutcome.blocked);
    expect(game.hearts, 2);
    expect(game.tap(1), MoveOutcome.exited);
    expect(game.tap(0), MoveOutcome.exited);
    expect(game.status, GameStatus.won);
  });

  test('switcher turns when another arrow exits', () {
    const s = Arrow(
        id: 3, cell: 0, direction: Direction.up, type: ArrowType.switcher);
    final result = const GameEngine().tap(row([s, b]), 1);
    expect(result.board.arrows[0]!.direction, Direction.right);
  });

  test('two arrows facing each other are stuck', () {
    const c = Arrow(id: 4, cell: 1, direction: Direction.left);
    expect(const GameEngine().validMoves(row([a, c])), isEmpty);
  });

  test('a long vehicle blocks by every cell and can be tapped anywhere', () {
    const long = Arrow(
        id: 5, cell: 1, direction: Direction.right, length: 2);
    final board = BoardState(
        rows: 1, columns: 4, arrows: [long, const Arrow(id: 6, cell: 2, direction: Direction.right)]);
    const engine = GameEngine();
    expect(engine.tap(board, 1).outcome, MoveOutcome.blocked);
    final after = engine.tap(board, 2).board;
    // Tap the rear cell of the long vehicle (cell 0).
    expect(engine.tap(after, 0).outcome, MoveOutcome.exited);
  });
}
