import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import '../lib/game/controllers/game_controller.dart';
import '../lib/game/generator/board_shuffler.dart';
import '../lib/game/generator/level_generator.dart';
import '../lib/game/logic/game_engine.dart';
import '../lib/game/solver/level_solver.dart';

void main() {
  const generator = LevelGenerator();
  const engine = GameEngine();

  test('every level replays to a clear board', () {
    for (final n in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 15, 25, 55, 85, 120, 150]) {
      for (final eased in [false, true]) {
        final level = generator.generate(n, eased: eased);
        var board = level.board;
        expect(level.solution, isNotEmpty, reason: 'level $n');
        for (final cell in level.solution) {
          var result = engine.tap(board, cell);
          if (result.outcome == MoveOutcome.cracked) {
            result = engine.tap(result.board, cell);
          }
          expect(result.outcome, MoveOutcome.exited, reason: 'level $n');
          board = result.board;
        }
        expect(board.isCleared, isTrue, reason: 'level $n');
      }
    }
  });

  test('levels use long vehicles and different shapes', () {
    final level = generator.generate(15);
    expect(level.board.arrows.values.any((a) => a.length > 1), isTrue);
    expect(generator.generate(7).board.holes, isNotEmpty);
    expect(generator.generate(6).board.holes, isEmpty);
  });

  test('shuffled board stays solvable', () {
    for (final n in [7, 25, 55]) {
      final board = generator.generate(n).board;
      final next = const BoardShuffler().shuffle(board, Random(1));
      expect(next, isNotNull, reason: 'level $n');
      expect(LevelSolver().solve(next!), isNotNull, reason: 'level $n');
    }
  });

  test('levels can be finished with the ring and parking slots', () {
    for (final n in [6, 7, 8, 15, 25, 26, 55, 85, 120]) {
      for (final eased in [false, true]) {
        final level = generator.generate(n, eased: eased);
        expect(level.ring.length, level.board.arrows.length, reason: '$n');
        final game = GameController(level.board,
            ring: level.ring, slots: level.slots);
        for (final cell in level.solution) {
          var outcome = game.tap(cell);
          if (outcome == MoveOutcome.cracked) outcome = game.tap(cell);
          expect(outcome, MoveOutcome.exited, reason: 'level $n');
        }
        expect(game.status, GameStatus.won, reason: 'level $n');
        expect(game.consumed, level.ring.length, reason: 'level $n');
      }
    }
  });

  test('a full parking lot refuses buses of the wrong colour', () {
    final level = generator.generate(6);
    final game = GameController(level.board, ring: level.ring, slots: 0);
    final wrong = [
      for (final cell in engine.validMoves(game.board))
        if (game.board.arrows[cell]!.colorIndex != game.frontColor) cell,
    ];
    if (wrong.isNotEmpty) {
      expect(game.tap(wrong.first), MoveOutcome.parkingFull);
    }
  });

  test('extra slot, combo and free nudge work', () {
    final level = generator.generate(6);
    final game =
        GameController(level.board, ring: level.ring, slots: level.slots);
    final before = game.slots;
    game.addSlot();
    expect(game.slots, before + 1);
    expect(game.parked.length, before + 1);
    final hints = game.hints;
    game.nudge();
    expect(game.hints, hints);
    expect(game.hintCell, isNotNull);
    for (final cell in level.solution) {
      final outcome = game.tap(cell);
      if (outcome == MoveOutcome.cracked) game.tap(cell);
    }
    expect(game.status, GameStatus.won);
    expect(game.bestCombo, greaterThanOrEqualTo(1));
  });
}
