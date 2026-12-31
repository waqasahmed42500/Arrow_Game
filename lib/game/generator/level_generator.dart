import 'dart:math';

import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';
import '../solver/level_solver.dart';
import 'difficulty_director.dart';
import 'level_composer.dart';
import 'tutorial_levels.dart';

class Level {
  const Level(this.number, this.board, this.score, this.solution,
      {this.ring = const [], this.slots = 5, this.pace = Pace.medium});
  final int number;
  final BoardState board;
  final double score;

  /// Head cells to tap, in order, that clear the board.
  final List<int> solution;

  /// Passenger groups on the ring, front first. Empty in the tutorial.
  final List<RingGroup> ring;

  /// Parking places for buses that leave before their passengers arrive.
  final int slots;

  /// How hard this level was planned to be.
  final Pace pace;
}

/// Same level number and ease flag always give the same level.
class LevelGenerator {
  const LevelGenerator();
  static const _engine = GameEngine();

  /// [eased] is true for the level after a rewarded ad. [adjust] moves the
  /// pace by that many steps: -1 for players who keep failing, +1 for those
  /// who breeze through.
  Level generate(int number, {bool eased = false, int adjust = 0}) {
    if (number <= 5) {
      final board = tutorialLevel(number);
      return Level(
        number,
        board,
        _score(board),
        LevelSolver().solve(board) ?? const [],
        pace: Pace.easy,
      );
    }

    final pace =
        DifficultyDirector.paceFor(number, adjust: adjust - (eased ? 1 : 0));
    final block = (number - 6) ~/ 10;
    final density = min(.9, .6 + min(block, 25) * .01 + pace.density);
    final wanted = pace == Pace.extreme ? 24 : 12;
    final candidates = <Level>[];

    // A candidate is accepted only after the complete game solver proves
    // that the board, passenger order and parking lot can all reach victory.
    for (var i = 0; candidates.length < wanted && i < wanted * 3; i++) {
      final seed =
          number * 10000 + pace.index * 1000 + (eased ? 500 : 0) + i;
      final (board, boardSolution) = _build(number, density, Random(seed));
      if (!_replay(board, boardSolution)) continue;

      final (ring, slots) = _ring(
        board,
        boardSolution,
        number,
        eased,
        pace,
        Random(seed ^ 0x5bd1e995),
      );

      final solver = LevelSolver(nodeLimit: 12000);
      final completeSolution = solver.solve(
        board,
        ring: ring,
        slots: slots,
      );

      if (completeSolution != null && !solver.gaveUp) {
        candidates.add(
          Level(
            number,
            board,
            _score(board),
            completeSolution,
            ring: ring,
            slots: slots,
            pace: pace,
          ),
        );
        continue;
      }

      // Safe fallback: restore the exact bus departure colour order and
      // validate that fallback through the same full-victory solver.
      final fallbackRing = [
        for (final cell in boardSolution)
          RingGroup(board.arrows[cell]!.colorIndex, 3 * board.arrows[cell]!.length),
      ];
      const fallbackSlots = 7;
      final fallbackSolver = LevelSolver(nodeLimit: 12000);
      final fallbackSolution = fallbackSolver.solve(
        board,
        ring: fallbackRing,
        slots: fallbackSlots,
      );

      if (fallbackSolution != null && !fallbackSolver.gaveUp) {
        candidates.add(
          Level(
            number,
            board,
            _score(board),
            fallbackSolution,
            ring: fallbackRing,
            slots: fallbackSlots,
            pace: pace,
          ),
        );
      }
    }

    if (candidates.isEmpty) {
      throw StateError(
        'Could not generate a solver-verified level for $number. '
        'No unverified fallback was used.',
      );
    }

    candidates.sort((a, b) => a.score.compareTo(b.score));
    return candidates[(pace.target * (candidates.length - 1)).round()];
  }

  (int, int) _size(int n) {
    if (n <= 20) return (8, 10);
    if (n <= 40) return (8, 12);
    if (n <= 70) return (9, 13);
    if (n <= 100) return (10, 14);
    return (10, 15);
  }

  List<ArrowType> _specials(int n) {
    if (n <= 20) return const [];
    if (n <= 40) return const [ArrowType.locked, ArrowType.chain];
    if (n <= 70) return const [ArrowType.ice, ArrowType.chain];
    if (n <= 100) return const [ArrowType.switcher, ArrowType.ice];
    return const [
      ArrowType.bomb,
      ArrowType.switcher,
      ArrowType.locked,
      ArrowType.chain,
      ArrowType.ice,
    ];
  }

  /// Level shapes cycle: square, circle, diamond, ring, cross, octagon.
  Set<int> _holes(int number, int columns, int rows) {
    if (number <= 5) return {};
    final shape = number % 6;
    final holes = <int>{};
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final dx = (c - (columns - 1) / 2) / (columns / 2);
        final dy = (r - (rows - 1) / 2) / (rows / 2);
        final round = dx * dx + dy * dy;
        final inside = switch (shape) {
          1 => round <= 1.0,
          2 => dx.abs() + dy.abs() <= 1.15,
          3 => round <= 1.0 && round >= .12,
          4 => dx.abs() <= .42 || dy.abs() <= .42,
          5 => dx.abs() + dy.abs() <= 1.5,
          _ => true,
        };
        if (!inside) holes.add(r * columns + c);
      }
    }
    return holes;
  }

  int _length(Random random) {
    final roll = random.nextDouble();
    return roll < .35 ? 1 : (roll < .8 ? 2 : 3);
  }

  /// Parks vehicles in reverse solution order, so a solution always exists.
  (BoardState, List<int>) _build(int number, double density, Random random) {
    final (columns, rows) = _size(number);
    final holes = _holes(number, columns, rows);
    final free = [
      for (var i = 0; i < rows * columns; i++)
        if (!holes.contains(i)) i,
    ]..shuffle(random);
    final walls = free.take(2 + min(4, number ~/ 30)).toSet();
    final wanted = ((free.length - walls.length) * density).round();
    final placed = <Arrow>[];
    var used = 0;

    BoardState view() => BoardState(
        rows: rows,
        columns: columns,
        arrows: placed,
        walls: walls,
        holes: holes);

    while (used < wanted) {
      final board = view();
      final options = <Arrow>[];
      for (final head in free) {
        if (walls.contains(head) || board.occupant(head) != null) continue;
        for (final d in Direction.values) {
          final probe = Arrow(id: placed.length, cell: head, direction: d);
          if (!_engine.isPathClear(board, probe)) continue;
          for (var length = 1; length <= 3; length++) {
            if (!_fits(board, head, d, length - 1)) break;
            options.add(Arrow(
                id: placed.length, cell: head, direction: d, length: length));
          }
        }
      }
      if (options.isEmpty) break;
      final want = _length(random);
      final pool = options.where((o) => o.length == want).toList();
      final choices = pool.isEmpty ? options : pool;
      var best = choices[random.nextInt(choices.length)];
      for (var i = 0; i < 3; i++) {
        final other = choices[random.nextInt(choices.length)];
        if (_blocked(placed, other, columns, rows) >
            _blocked(placed, best, columns, rows)) {
          best = other;
        }
      }
      placed.add(best);
      used += best.length;
    }

    final solution = placed.reversed.toList();
    final types = _specials(number);
    final order = <PlannedArrow>[];
    for (var k = 0; k < solution.length; k++) {
      final a = solution[k];
      var type = ArrowType.normal;
      if (types.isNotEmpty && random.nextDouble() < .15) {
        type = types[random.nextInt(types.length)];
      }
      final rotates = type == ArrowType.switcher || type == ArrowType.bomb;
      if (a.length > 1 && rotates) type = ArrowType.normal;
      if (k == 0 && (type == ArrowType.locked || type == ArrowType.chain)) {
        type = ArrowType.normal;
      }
      order.add(PlannedArrow(
        Arrow(
          id: a.id,
          cell: a.cell,
          direction: a.direction,
          type: type,
          // At most 5, so a locked vehicle never stays shut for long.
          unlockAfter:
              type == ArrowType.locked ? 1 + random.nextInt(min(k, 5)) : 0,
          needsId:
              type == ArrowType.chain ? solution[random.nextInt(k)].id : null,
          iced: type == ArrowType.ice,
          colorIndex: random.nextInt(8),
          length: a.length,
        ),
        a.direction,
      ));
    }
    final board = BoardState(
        rows: rows,
        columns: columns,
        walls: walls,
        holes: holes,
        arrows: compose(order, columns));
    return (board, [for (final a in solution) a.cell]);
  }

  /// True if the body cell [back] steps behind the head is free.
  bool _fits(BoardState board, int head, Direction d, int back) {
    final r = head ~/ board.columns - d.dr * back;
    final c = head % board.columns - d.dc * back;
    if (r < 0 || r >= board.rows || c < 0 || c >= board.columns) return false;
    final cell = r * board.columns + c;
    return !board.holes.contains(cell) &&
        !board.walls.contains(cell) &&
        board.occupant(cell) == null;
  }

  /// How many parked vehicles would be blocked by [candidate].
  int _blocked(List<Arrow> placed, Arrow candidate, int columns, int rows) {
    final body = candidate.footprint(columns).toSet();
    var count = 0;
    for (final a in placed) {
      var r = a.cell ~/ columns + a.direction.dr;
      var c = a.cell % columns + a.direction.dc;
      while (r >= 0 && r < rows && c >= 0 && c < columns) {
        if (body.contains(r * columns + c)) {
          count++;
          break;
        }
        r += a.direction.dr;
        c += a.direction.dc;
      }
    }
    return count;
  }

  /// Builds the passenger ring. The ring order is the solution order with
  /// some shuffling, so the level can always be finished with the returned
  /// number of parking slots.
  (List<RingGroup>, int) _ring(BoardState board, List<int> solution,
      int number, bool eased, Pace pace, Random random) {
    if (number < 6) return (const [], 5);
    final vehicles = [for (final cell in solution) board.arrows[cell]!];
    final block = (number - 6) ~/ 10;
    var window = (2 + block ~/ 3 + pace.window).clamp(1, 8).toInt();
    final floor = max(3, pace.minSlots - (number > 100 ? 2 : (number > 40 ? 1 : 0)));
    final slack = pace.slack + (eased ? 1 : 0);
    late List<Arrow> order;
    late int needed;
    while (true) {
      order = List.of(vehicles);
      for (var i = 0; i < order.length; i++) {
        final j = i + random.nextInt(min(window, order.length - i));
        final swap = order[i];
        order[i] = order[j];
        order[j] = swap;
      }
      needed = _slotsNeeded([for (final v in vehicles) v.colorIndex],
          [for (final v in order) v.colorIndex]);
      if (needed <= 6 || window == 1) break;
      window--;
    }
    return (
      [for (final v in order) RingGroup(v.colorIndex, 3 * v.length)],
      min(7, max(floor, needed + slack)),
    );
  }

  /// Most buses that wait at once if the player follows the solution.
  int _slotsNeeded(List<int> leaving, List<int> ring) {
    var consumed = 0;
    var worst = 0;
    final waiting = <int>[];
    for (final colour in leaving) {
      if (consumed < ring.length && ring[consumed] == colour) {
        consumed++;
      } else {
        waiting.add(colour);
      }
      while (consumed < ring.length && waiting.remove(ring[consumed])) {
        consumed++;
      }
      worst = max(worst, waiting.length);
    }
    return worst;
  }

  /// Plays the stored solution with the real rules.
  bool _replay(BoardState board, List<int> cells) {
    var current = board;
    for (final cell in cells) {
      var result = _engine.tap(current, cell);
      if (result.outcome == MoveOutcome.cracked) {
        result = _engine.tap(result.board, cell);
      }
      if (result.outcome != MoveOutcome.exited) return false;
      current = result.board;
    }
    return current.isCleared;
  }

  /// Fewer free vehicles, deeper chains, more vehicles and specials score higher.
  double _score(BoardState board) {
    final total = board.arrows.length;
    final free = _engine.validMoves(board).length / total;
    var rest = board;
    var depth = 0;
    while (!rest.isCleared) {
      final open = _engine.validMoves(rest).toSet();
      if (open.isEmpty) break;
      rest = rest.withArrows(
          rest.arrows.values.where((a) => !open.contains(a.cell)));
      depth++;
    }
    final special =
        board.arrows.values.where((a) => a.type != ArrowType.normal).length;
    return (1 - free) * 40 + depth * 3 + total * .5 + special * 2;
  }
}