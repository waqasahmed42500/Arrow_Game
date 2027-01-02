import 'dart:math';

import '../daily/daily_challenge.dart';
import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';
import '../solver/level_solver.dart';
import 'board_shapes.dart';
import 'difficulty_director.dart';
import 'level_composer.dart';
import 'tutorial_levels.dart';

class Level {
  const Level(
    this.number,
    this.board,
    this.score,
    this.solution, {
    this.ring = const [],
    this.slots = 5,
    this.pace = Pace.medium,
  });

  final int number;
  final BoardState board;
  final double score;
  final List<int> solution;
  final List<RingGroup> ring;
  final int slots;
  final Pace pace;
}

class LevelGenerator {
  const LevelGenerator();

  static const _engine = GameEngine();

  /// Generates a normal progression level.
  ///
  /// Existing callers remain compatible.
  Level generate(
    int number, {
    bool eased = false,
    int adjust = 0,
  }) {
    return _generate(
      number,
      eased: eased,
      adjust: adjust,
    );
  }

  /// Generates a deterministic daily challenge.
  ///
  /// The same challenge seed and difficulty always produce
  /// the same validated board, ring and parking configuration.
  Level generateDaily(DailyChallenge challenge) {
    final pace = switch (challenge.difficulty) {
      DailyDifficulty.easy => Pace.easy,
      DailyDifficulty.medium => Pace.medium,
      DailyDifficulty.hard => Pace.hard,
    };

    return _generate(
      challenge.levelNumber,
      fixedPace: pace,
      seedOverride: challenge.seed,
    );
  }

  Level _generate(
    int number, {
    bool eased = false,
    int adjust = 0,
    Pace? fixedPace,
    int? seedOverride,
  }) {
    if (number <= 5) {
      final board = tutorialLevel(number);
      final solver = LevelSolver();
      final solution = solver.solve(board);

      if (solution == null || solver.gaveUp) {
        throw StateError(
          'Could not validate tutorial level $number.',
        );
      }

      return Level(
        number,
        board,
        _score(board),
        solution,
        pace: Pace.easy,
      );
    }

    final pace = fixedPace ??
        DifficultyDirector.paceFor(
          number,
          adjust: adjust - (eased ? 1 : 0),
        );

    final block = (number - 6) ~/ 10;
    final density = min(.78, .64 + min(block, 12) * .01 + pace.density);
    final wanted = pace == Pace.extreme ? 14 : 8;
    final candidates = <Level>[];

    for (var i = 0; candidates.length < wanted && i < wanted * 3; i++) {
      final seed = seedOverride == null
          ? number * 10000 +
              pace.index * 1000 +
              (eased ? 500 : 0) +
              i
          : seedOverride + i * 7919;

      final (board, boardSolution) = _build(
        number,
        density,
        Random(seed),
      );

      if (!_replay(board, boardSolution)) continue;

      final (ring, slots) = _ring(
        board,
        boardSolution,
        number,
        eased,
        pace,
        Random(seed ^ 0x5bd1e995),
      );

      // The building order solves the level and was replayed above; only its
      // parking need is left to check. Quick even on crowded boards.
      if (_slotsNeeded(
            [for (final c in boardSolution) board.arrows[c]!.colorIndex],
            [for (final group in ring) group.color],
          ) >
          slots) {
        continue;
      }

      candidates.add(
        Level(
          number,
          board,
          _score(board),
          boardSolution,
          ring: ring,
          slots: slots,
          pace: pace,
        ),
      );
    }

    if (candidates.isEmpty) {
      throw StateError(
        'Could not generate a validated level for $number '
        '(${pace.name}, eased: $eased).',
      );
    }

    candidates.sort((a, b) => a.score.compareTo(b.score));

    final selectedIndex =
        (pace.target * (candidates.length - 1)).round();

    return candidates[selectedIndex];
  }

  /// More cells mean smaller vehicles and a clearer shape.
  (int, int) _size(int n) {
    if (n <= 10) return (8, 10);
    if (n <= 30) return (9, 11);
    if (n <= 70) return (10, 12);
    return (10, 13);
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

  Set<int> _holes(int number, int columns, int rows) =>
      number <= 5 ? {} : shapeHoles(number - 6, columns, rows);

  /// Plenty of small cars, which fill the edges of a shape neatly.
  int _length(Random random) {
    final roll = random.nextDouble();
    return roll < .38 ? 1 : (roll < .8 ? 2 : 3);
  }

  /// Cells between the front of a vehicle and the edge it drives to.
  int _depth(Arrow a, int columns, int rows) => switch (a.direction) {
        Direction.up => a.cell ~/ columns,
        Direction.down => rows - 1 - a.cell ~/ columns,
        Direction.left => a.cell % columns,
        Direction.right => columns - 1 - a.cell % columns,
      };

  (BoardState, List<int>) _build(
    int number,
    double density,
    Random random,
  ) {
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
          holes: holes,
        );

    while (used < wanted) {
      final board = view();
      final options = <Arrow>[];

      for (final head in free) {
        if (walls.contains(head) || board.occupant(head) != null) {
          continue;
        }

        for (final direction in Direction.values) {
          final probe = Arrow(
            id: placed.length,
            cell: head,
            direction: direction,
          );

          if (!_engine.isPathClear(board, probe)) continue;

          for (var length = 1; length <= 3; length++) {
            if (!_fits(board, head, direction, length - 1)) break;

            options.add(
              Arrow(
                id: placed.length,
                cell: head,
                direction: direction,
                length: length,
              ),
            );
          }
        }
      }

      if (options.isEmpty) break;

      final want = _length(random);
      final pool = options.where((o) => o.length == want).toList();
      final choices = pool.isEmpty ? options : pool;

      // Fill from the inside out, which packs the board tighter.
      double worth(Arrow a) =>
          _depth(a, columns, rows) * 2 +
          _blocked(placed, a, columns, rows) +
          random.nextDouble();
      var best = choices[random.nextInt(choices.length)];
      var bestWorth = worth(best);
      for (var i = 0; i < 9; i++) {
        final other = choices[random.nextInt(choices.length)];
        final value = worth(other);
        if (value > bestWorth) {
          best = other;
          bestWorth = value;
        }
      }
      placed.add(best);
      used += best.length;
    }

    final solution = placed.reversed.toList();
    final types = _specials(number);
    final order = <PlannedArrow>[];

    for (var k = 0; k < solution.length; k++) {
      final arrow = solution[k];
      var type = ArrowType.normal;

      if (types.isNotEmpty && random.nextDouble() < .15) {
        type = types[random.nextInt(types.length)];
      }

      final rotates =
          type == ArrowType.switcher || type == ArrowType.bomb;

      if (arrow.length > 1 && rotates) {
        type = ArrowType.normal;
      }

      if (k == 0 &&
          (type == ArrowType.locked || type == ArrowType.chain)) {
        type = ArrowType.normal;
      }

      order.add(
        PlannedArrow(
          Arrow(
            id: arrow.id,
            cell: arrow.cell,
            direction: arrow.direction,
            type: type,
            unlockAfter: type == ArrowType.locked
                ? 1 + random.nextInt(min(k, 5))
                : 0,
            needsId: type == ArrowType.chain
                ? solution[random.nextInt(k)].id
                : null,
            iced: type == ArrowType.ice,
            colorIndex: random.nextInt(8),
            length: arrow.length,
          ),
          arrow.direction,
        ),
      );
    }

    final board = BoardState(
      rows: rows,
      columns: columns,
      walls: walls,
      holes: holes,
      arrows: compose(order, columns),
    );

    return (board, [for (final a in solution) a.cell]);
  }

  bool _fits(BoardState board, int head, Direction direction, int back) {
    final row = head ~/ board.columns - direction.dr * back;
    final col = head % board.columns - direction.dc * back;

    if (row < 0 ||
        row >= board.rows ||
        col < 0 ||
        col >= board.columns) {
      return false;
    }

    final cell = row * board.columns + col;

    return !board.holes.contains(cell) &&
        !board.walls.contains(cell) &&
        board.occupant(cell) == null;
  }

  int _blocked(
    List<Arrow> placed,
    Arrow candidate,
    int columns,
    int rows,
  ) {
    final body = candidate.footprint(columns).toSet();
    var count = 0;

    for (final arrow in placed) {
      var row = arrow.cell ~/ columns + arrow.direction.dr;
      var col = arrow.cell % columns + arrow.direction.dc;

      while (row >= 0 && row < rows && col >= 0 && col < columns) {
        if (body.contains(row * columns + col)) {
          count++;
          break;
        }

        row += arrow.direction.dr;
        col += arrow.direction.dc;
      }
    }

    return count;
  }

  (List<RingGroup>, int) _ring(
    BoardState board,
    List<int> solution,
    int number,
    bool eased,
    Pace pace,
    Random random,
  ) {
    if (number < 6) return (const [], 5);

    final vehicles = [
      for (final cell in solution) board.arrows[cell]!,
    ];

    final block = (number - 6) ~/ 10;
    var window = (2 + block ~/ 3 + pace.window).clamp(1, 8);
    final floor = max(
      3,
      pace.minSlots -
          (number > 100 ? 2 : (number > 40 ? 1 : 0)),
    );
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

      needed = _slotsNeeded(
        [for (final vehicle in vehicles) vehicle.colorIndex],
        [for (final vehicle in order) vehicle.colorIndex],
      );

      if (needed <= 6 || window == 1) break;
      window--;
    }

    return (
      [
        for (final vehicle in order)
          RingGroup(vehicle.colorIndex, 3 * vehicle.length),
      ],
      min(7, max(floor, needed + slack)),
    );
  }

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

      while (consumed < ring.length &&
          waiting.remove(ring[consumed])) {
        consumed++;
      }

      worst = max(worst, waiting.length);
    }

    return worst;
  }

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

  double _score(BoardState board) {
    final total = board.arrows.length;
    if (total == 0) return 0;

    final free = _engine.validMoves(board).length / total;
    var rest = board;
    var depth = 0;

    while (!rest.isCleared) {
      final open = _engine.validMoves(rest).toSet();
      if (open.isEmpty) break;

      rest = rest.withArrows(
        rest.arrows.values.where((a) => !open.contains(a.cell)),
      );

      depth++;
    }

    final special = board.arrows.values
        .where((a) => a.type != ArrowType.normal)
        .length;

    return (1 - free) * 40 + depth * 3 + total * .5 + special * 2;
  }
}