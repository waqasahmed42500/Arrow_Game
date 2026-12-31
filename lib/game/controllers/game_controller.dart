import 'dart:math';

import 'package:flutter/foundation.dart';

import '../generator/board_shuffler.dart';
import '../logic/game_engine.dart';
import '../models/arrow.dart';
import '../models/board_state.dart';
import '../models/lot_state.dart';
import '../solver/level_solver.dart';

enum GameStatus { playing, paused, won, stuck, failed }

class _Snapshot {
  _Snapshot(this.board, this.consumed, this.parked, this.combo, this.lengths);
  final Map<int, int> lengths;
  final BoardState board;
  final int consumed;
  final List<int?> parked;
  final int combo;
}

/// Rules of the ring: a bus that leaves the board boards the front group if
/// the colours match. Otherwise it waits in a parking slot until its colour
/// reaches the front. With no free slot, only matching buses may leave.
class GameController extends ChangeNotifier {
  GameController(
    this.initial, {
    List<RingGroup> ring = const [],
    this.slots = 5,
    this.hints = 3,
    this.undos = 3,
    this.bombs = 1,
    this.shuffles = 1,
  })  : _board = initial,
        ring = List.of(ring),
        _startRing = ring,
        parked = List<int?>.filled(slots, null, growable: true);

  static const maxHearts = 3;
  final BoardState initial;
  final List<RingGroup> ring;
  final List<RingGroup> _startRing;
  bool policeUsed = false;
  int slots;
  final GameEngine engine = const GameEngine();
  final List<_Snapshot> _history = [];
  final List<LotEvent> _events = [];
  Map<int, int> parkedLength = {};

  BoardState _board;
  List<int?> parked;
  int consumed = 0;

  /// Boardings in a row without parking, and the best of this level.
  int combo = 0;
  int bestCombo = 0;
  int hearts = maxHearts;
  int moves = 0;
  int hints;
  int undos;
  int bombs;
  int shuffles;
  int? hintCell;
  GameStatus status = GameStatus.playing;

  BoardState get board => _board;
  double get progress =>
      _board.total == 0 ? 1 : _board.cleared / _board.total;
  int get stars => hearts.clamp(1, maxHearts).toInt();

  /// Colour the ring is waiting for, or null when there is no ring.
  int? get frontColor => consumed < ring.length ? ring[consumed].color : null;

  bool get _hasSlot => parked.contains(null);

  bool _canLeave(Arrow a) =>
      ring.isEmpty || a.colorIndex == frontColor || _hasSlot;

  bool _playable(Arrow a) => a.iced || _canLeave(a);

  /// True when it is proven that no order of taps can finish from here.
  bool deadEnd = false;

  List<int>? _solve(BoardState from, LevelSolver solver) => solver.solve(from,
      ring: ring,
      consumed: consumed,
      waiting: parked.whereType<int>().toList(),
      slots: slots);

  /// Only checked when parking is nearly full, to keep every tap quick.
  void _checkDeadEnd() {
    deadEnd = false;
    if (ring.isEmpty || status != GameStatus.playing) return;
    if (parked.where((p) => p == null).length > 1) return;
    final solver = LevelSolver(nodeLimit: 600);
    deadEnd = _solve(_board, solver) == null && !solver.gaveUp;
  }

  /// Events for the parking panel to animate. Reading them clears the list.
  List<LotEvent> takeEvents() {
    final out = List.of(_events);
    _events.clear();
    return out;
  }

  MoveOutcome tap(int cell) {
    if (status != GameStatus.playing) return MoveOutcome.ignored;
    final result = engine.tap(_board, cell);
    switch (result.outcome) {
      case MoveOutcome.exited:
        if (!_canLeave(result.arrow!)) return MoveOutcome.parkingFull;
        _commit(result.board, left: result.arrow);
      case MoveOutcome.cracked:
        _commit(result.board);
      case MoveOutcome.blocked:
        hearts--;
        if (hearts <= 0) status = GameStatus.failed;
        notifyListeners();
      case MoveOutcome.locked:
      case MoveOutcome.parkingFull:
      case MoveOutcome.ignored:
        break;
    }
    return result.outcome;
  }

  void _commit(BoardState next, {Arrow? left}) {
    _history.add(_Snapshot(
        _board, consumed, List.of(parked), combo, Map.of(parkedLength)));
    _board = next;
    moves++;
    hintCell = null;
    if (left != null) _settle(left.colorIndex, left.length);
    _refreshStatus();
    notifyListeners();
  }

  /// A bus of [color] has just left the board.
  void _settle(int color, int length) {
    if (ring.isEmpty) return;
    if (consumed < ring.length && ring[consumed].color == color) {
      combo++;
      bestCombo = max(bestCombo, combo);
      _events.add(LotEvent.board(color, -1, combo, length));
      consumed++;
    } else {
      combo = 0;
      final slot = parked.indexOf(null);
      parked[slot] = color;
      parkedLength[slot] = length;
      _events.add(LotEvent.park(color, slot, length));
    }
    // Parked buses whose colour has reached the front board at once.
    while (consumed < ring.length) {
      final want = ring[consumed].color;
      final slot = parked.indexOf(want);
      if (slot < 0) break;
      parked[slot] = null;
      combo++;
      bestCombo = max(bestCombo, combo);
      _events.add(
          LotEvent.board(want, slot, combo, parkedLength[slot] ?? 1));
      consumed++;
    }
  }

  void _refreshStatus() {
    deadEnd = false;
    if (status == GameStatus.paused || status == GameStatus.failed) return;
    if (_board.isCleared) {
      status = GameStatus.won;
    } else if (!engine
        .validMoves(_board)
        .any((cell) => _playable(_board.arrows[cell]!))) {
      status = GameStatus.stuck;
    } else {
      status = GameStatus.playing;
    }
    _checkDeadEnd();
  }

  /// The most useful bus to point at: one the ring is waiting for.
  int? _chooseHint() {
    final options = [
      for (final cell in engine.validMoves(_board))
        if (_playable(_board.arrows[cell]!)) cell,
    ];
    if (options.isEmpty) return null;
    final solver = LevelSolver(nodeLimit: 3000);
    final path = _solve(_board, solver);
    if (path != null && path.isNotEmpty) return path.first;
    if (!solver.gaveUp) {
      // No way to finish: say so instead of pointing further into the trap.
      deadEnd = true;
      return null;
    }
    return options.firstWhere(
        (cell) => _board.arrows[cell]!.colorIndex == frontColor,
        orElse: () => options.first);
  }

  void useHint() {
    if (status != GameStatus.playing || hints <= 0) return;
    final pick = _chooseHint();
    if (pick == null) {
      notifyListeners();
      return;
    }
    hints--;
    hintCell = pick;
    notifyListeners();
  }

  /// A free hint after a long pause. It costs nothing.
  void nudge() {
    if (status != GameStatus.playing || hintCell != null) return;
    hintCell = _chooseHint();
    if (hintCell != null) notifyListeners();
  }

  /// Opens one more parking slot, for example after a rewarded ad.
  void addSlot() {
    slots++;
    parked = [...parked, null];
    _events.add(
        LotEvent.reset(consumed, List.of(parked), Map.of(parkedLength)));
    _refreshStatus();
    notifyListeners();
  }

  /// Restores the previous position. Lost hearts stay lost.
  void undo() {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    if (!allowed || undos <= 0 || _history.isEmpty) return;
    undos--;
    final back = _history.removeLast();
    _board = back.board;
    consumed = back.consumed;
    parked = List.of(back.parked);
    parkedLength = Map.of(back.lengths);
    while (parked.length < slots) {
      parked.add(null);
    }
    combo = back.combo;
    hintCell = null;
    _events.add(
        LotEvent.reset(consumed, List.of(parked), Map.of(parkedLength)));
    _refreshStatus();
    notifyListeners();
  }

  /// The officer is offered once a level, when at most one space is free.
  bool get policeNeeded =>
      !policeUsed &&
      ring.isNotEmpty &&
      (status == GameStatus.playing || status == GameStatus.stuck) &&
      parked.any((p) => p != null) &&
      parked.where((p) => p == null).length <= 1;

  /// Every parked bus takes its passengers and leaves. The matching group
  /// moves to the front of the ring, so no one is left without a bus and the
  /// level can still be finished.
  bool callPolice() {
    // The space left is not checked again: the player may have watched an ad.
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    if (!allowed || policeUsed || !parked.any((p) => p != null)) return false;
    var at = consumed;
    for (var slot = 0; slot < parked.length; slot++) {
      final color = parked[slot];
      if (color == null) continue;
      final i = ring.indexWhere((g) => g.color == color, at);
      if (i < 0) continue;
      ring.insert(at, ring.removeAt(i));
      parked[slot] = null;
      _events.add(LotEvent.board(color, slot, 1, parkedLength[slot] ?? 1));
      at++;
    }
    consumed = at;
    policeUsed = true;
    // Undo must not reach back to the old order of the ring.
    _history.clear();
    hintCell = null;
    status = GameStatus.playing;
    _refreshStatus();
    notifyListeners();
    return true;
  }

  /// Power-up: sends any one bus away, ignoring the road. The parking rules
  /// still apply, so it can rescue a stuck board but never skips the ring.
  bool useBomb(int cell) {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    final target = _board.occupant(cell);
    if (!allowed || bombs <= 0 || target == null || !_canLeave(target)) {
      return false;
    }
    bombs--;
    _commit(
      _board.withArrows(
          _board.arrows.values.where((a) => a.cell != target.cell)),
      left: target,
    );
    return true;
  }

  /// Power-up: new directions that are guaranteed solvable.
  void shuffle() {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    if (!allowed || shuffles <= 0) return;
    // Keep only a layout that can be finished with the current parking.
    final random = Random();
    for (var i = 0; i < 12; i++) {
      final next = const BoardShuffler().shuffle(_board, random);
      if (next == null) continue;
      if (_solve(next, LevelSolver(nodeLimit: 800)) == null) continue;
      shuffles--;
      _commit(next);
      return;
    }
  }

  /// Call after a rewarded ad for an undo, bomb or shuffle.
  void grantUndo() {
    undos++;
    notifyListeners();
  }

  void grantBomb() {
    bombs++;
    notifyListeners();
  }

  void grantShuffle() {
    shuffles++;
    notifyListeners();
  }

  /// Call after a rewarded ad for a hint.
  void grantHint() {
    hints++;
    notifyListeners();
  }

  /// Call after a rewarded ad.
  void revive() {
    if (status != GameStatus.failed) return;
    hearts = 1;
    hints++;
    status = GameStatus.playing;
    _refreshStatus();
    notifyListeners();
  }

  void togglePause() {
    if (status == GameStatus.playing) {
      status = GameStatus.paused;
    } else if (status == GameStatus.paused) {
      status = GameStatus.playing;
    }
    notifyListeners();
  }

  void restart() {
    _board = initial;
    ring.setAll(0, _startRing);
    policeUsed = false;
    _history.clear();
    hearts = maxHearts;
    moves = 0;
    consumed = 0;
    combo = 0;
    bestCombo = 0;
    deadEnd = false;
    parked = List<int?>.filled(slots, null, growable: true);
    parkedLength = {};
    hintCell = null;
    status = GameStatus.playing;
    _events.add(LotEvent.reset(0, List.of(parked)));
    notifyListeners();
  }
}