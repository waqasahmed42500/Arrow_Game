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

class GameController extends ChangeNotifier {
  GameController(
    this.initial, {
    List<RingGroup> ring = const [],
    this.slots = 5,
    this.hints = 3,
    this.undos = 3,
    this.bombs = 1,
    this.shuffles = 1,
    this.dailyMode = false,
    this.dailyMoveLimit,
    int? dailyHeartLimit,
  })  : _board = initial,
        ring = List.of(ring),
        _startRing = List.of(ring),
        hearts = dailyHeartLimit ?? maxHearts,
        parked = List<int?>.filled(slots, null, growable: true);

  static const maxHearts = 3;

  final BoardState initial;
  final List<RingGroup> ring;
  final List<RingGroup> _startRing;

  final bool dailyMode;
  final int? dailyMoveLimit;

  bool policeUsed = false;
  int slots;

  final GameEngine engine = const GameEngine();
  final List<_Snapshot> _history = [];
  final List<LotEvent> _events = [];

  Map<int, int> parkedLength = {};

  BoardState _board;
  List<int?> parked;
  int consumed = 0;

  int combo = 0;
  int bestCombo = 0;
  int hearts;
  int moves = 0;

  int hints;
  int undos;
  int bombs;
  int shuffles;

  int? hintCell;
  GameStatus status = GameStatus.playing;

  int failedAttempts = 0;
  int restartCount = 0;
  int blockedMoves = 0;
  int parkingFullEvents = 0;
  int hintsUsed = 0;
  int undosUsed = 0;
  int bombsUsed = 0;
  int shufflesUsed = 0;

  bool get officerUsed => policeUsed;

  BoardState get board => _board;

  double get progress => _board.total == 0 ? 1 : _board.cleared / _board.total;

  int get stars => hearts.clamp(1, maxHearts).toInt();

  int? get frontColor => consumed < ring.length ? ring[consumed].color : null;

  bool get _hasSlot => parked.contains(null);

  bool get _parkingEmpty => !parked.any((color) => color != null);

  bool get isVictory =>
      _board.isCleared &&
      (ring.isEmpty || consumed == ring.length) &&
      _parkingEmpty;

  bool get moveLimitReached =>
      dailyMode && dailyMoveLimit != null && moves >= dailyMoveLimit!;

  int get remainingMoves =>
      dailyMoveLimit == null ? 0 : max(0, dailyMoveLimit! - moves);

  bool _canLeave(Arrow arrow) =>
      ring.isEmpty || arrow.colorIndex == frontColor || _hasSlot;

  bool _playable(Arrow arrow) => arrow.iced || _canLeave(arrow);

  bool deadEnd = false;

  List<int>? _solve(BoardState from, LevelSolver solver) => solver.solve(
        from,
        ring: ring,
        consumed: consumed,
        waiting: parked.whereType<int>().toList(),
        slots: slots,
      );

  void _checkDeadEnd() {
    deadEnd = false;

    if (ring.isEmpty || status != GameStatus.playing) return;

    if (_board.isCleared) {
      deadEnd = !isVictory;
      return;
    }

    if (parked.where((p) => p == null).length > 1) return;

    final solver = LevelSolver(nodeLimit: 600);
    deadEnd = _solve(_board, solver) == null && !solver.gaveUp;
  }

  List<LotEvent> takeEvents() {
    final out = List.of(_events);
    _events.clear();
    return out;
  }

  MoveOutcome tap(int cell) {
    if (status != GameStatus.playing) {
      return MoveOutcome.ignored;
    }

    final previousStatus = status;
    final result = engine.tap(_board, cell);

    switch (result.outcome) {
      case MoveOutcome.exited:
        if (!_canLeave(result.arrow!)) {
          parkingFullEvents++;
          notifyListeners();
          return MoveOutcome.parkingFull;
        }
        _commit(result.board, left: result.arrow);

      case MoveOutcome.cracked:
        _commit(result.board);

      case MoveOutcome.blocked:
        blockedMoves++;
        hearts--;

        if (hearts <= 0) {
          hearts = 0;
          status = GameStatus.failed;
        }

        if (previousStatus != GameStatus.failed &&
            status == GameStatus.failed) {
          failedAttempts++;
        }

        notifyListeners();

      case MoveOutcome.locked:
        break;

      case MoveOutcome.parkingFull:
        parkingFullEvents++;
        notifyListeners();

      case MoveOutcome.ignored:
        break;
    }

    return result.outcome;
  }

  void _commit(BoardState next, {Arrow? left}) {
    if (status != GameStatus.playing) return;

    _history.add(
      _Snapshot(
        _board,
        consumed,
        List.of(parked),
        combo,
        Map.of(parkedLength),
      ),
    );

    _board = next;
    moves++;
    hintCell = null;

    if (left != null) {
      _settle(left.colorIndex, left.length);
    }

    _refreshStatus();
    notifyListeners();
  }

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

      if (slot < 0) return;

      parked[slot] = color;
      parkedLength[slot] = length;
      _events.add(LotEvent.park(color, slot, length));
    }

    while (consumed < ring.length) {
      final wanted = ring[consumed].color;
      final slot = parked.indexOf(wanted);

      if (slot < 0) break;

      final parkedVehicleLength = parkedLength.remove(slot) ?? 1;
      parked[slot] = null;

      combo++;
      bestCombo = max(bestCombo, combo);

      _events.add(
        LotEvent.board(wanted, slot, combo, parkedVehicleLength),
      );
      consumed++;
    }
  }

  void _refreshStatus() {
    deadEnd = false;

    if (status == GameStatus.paused || status == GameStatus.failed) {
      return;
    }

    if (isVictory) {
      status = GameStatus.won;
    } else if (dailyMode && moveLimitReached) {
      status = GameStatus.failed;
      failedAttempts++;
    } else if (_board.isCleared) {
      status = GameStatus.stuck;
    } else if (!engine.validMoves(_board).any(
          (cell) => _playable(_board.arrows[cell]!),
        )) {
      status = GameStatus.stuck;
    } else {
      status = GameStatus.playing;
    }

    _checkDeadEnd();
  }

  int? _chooseHint() {
    final options = [
      for (final cell in engine.validMoves(_board))
        if (_playable(_board.arrows[cell]!)) cell,
    ];

    if (options.isEmpty) return null;

    final solver = LevelSolver(nodeLimit: 3000);
    final path = _solve(_board, solver);

    if (path != null && path.isNotEmpty) {
      return path.first;
    }

    if (!solver.gaveUp) {
      deadEnd = true;
      return null;
    }

    return options.firstWhere(
      (cell) => _board.arrows[cell]!.colorIndex == frontColor,
      orElse: () => options.first,
    );
  }

  void useHint() {
    if (dailyMode || status != GameStatus.playing || hints <= 0) return;

    final pick = _chooseHint();

    if (pick == null) {
      notifyListeners();
      return;
    }

    hints--;
    hintsUsed++;
    hintCell = pick;
    notifyListeners();
  }

  void nudge() {
    if (dailyMode || status != GameStatus.playing || hintCell != null) {
      return;
    }

    hintCell = _chooseHint();

    if (hintCell != null) notifyListeners();
  }

  /// Also works when stuck: a full parking is when the extra space is needed,
  /// and the player has watched an ad for it.
  void addSlot() {
    final allowed = status == GameStatus.playing || status == GameStatus.stuck;
    if (dailyMode || !allowed) return;

    slots++;
    parked = [...parked, null];

    _events.add(
      LotEvent.reset(consumed, List.of(parked), Map.of(parkedLength)),
    );

    // Judged afresh now that there is more room.
    status = GameStatus.playing;
    _refreshStatus();
    notifyListeners();
  }

  void undo() {
    if (dailyMode) return;

    final allowed = status == GameStatus.playing || status == GameStatus.stuck;

    if (!allowed || undos <= 0 || _history.isEmpty) return;

    undos--;
    undosUsed++;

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
      LotEvent.reset(consumed, List.of(parked), Map.of(parkedLength)),
    );

    _refreshStatus();
    notifyListeners();
  }

  bool get policeNeeded =>
      !dailyMode &&
      !policeUsed &&
      ring.isNotEmpty &&
      (status == GameStatus.playing || status == GameStatus.stuck) &&
      parked.any((p) => p != null) &&
      parked.where((p) => p == null).length <= 1;

  /// Uses up the officer's one visit; he then calls [towSlot] for each
  /// parked vehicle.
  bool startPolice() {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    if (!allowed || policeUsed || !parked.any((p) => p != null)) return false;
    policeUsed = true;
    // Undo must not reach back to the old order of the ring.
    _history.clear();
    hintCell = null;
    notifyListeners();
    return true;
  }

  /// The vehicle in [slot] leaves with its passengers. Their group moves to
  /// the front of the ring, so the level can still be finished.
  void towSlot(int slot) {
    final color = slot < parked.length ? parked[slot] : null;
    if (color == null) return;
    final i = ring.indexWhere((g) => g.color == color, consumed);
    if (i < 0) return;
    ring.insert(consumed, ring.removeAt(i));
    parked[slot] = null;
    _events.add(LotEvent.board(color, slot, 1, parkedLength[slot] ?? 1));
    consumed++;
    status = GameStatus.playing;
    _refreshStatus();
    notifyListeners();
  }

  bool useBomb(int cell) {
    if (dailyMode) return false;

    final allowed = status == GameStatus.playing || status == GameStatus.stuck;

    final target = _board.occupant(cell);

    if (!allowed || bombs <= 0 || target == null || !_canLeave(target)) {
      return false;
    }

    bombs--;
    bombsUsed++;

    _commit(
      _board.withArrows(
        _board.arrows.values.where((arrow) => arrow.cell != target.cell),
      ),
      left: target,
    );

    return true;
  }

  void shuffle() {
    if (dailyMode) return;

    final allowed = status == GameStatus.playing || status == GameStatus.stuck;

    if (!allowed || shuffles <= 0) return;

    final random = Random();

    for (var i = 0; i < 12; i++) {
      final next = const BoardShuffler().shuffle(_board, random);

      if (next == null) continue;

      final solver = LevelSolver(nodeLimit: 800);
      final solution = _solve(next, solver);

      if (solution == null || solver.gaveUp) continue;

      shuffles--;
      shufflesUsed++;
      _commit(next);
      return;
    }
  }

  void grantUndo() {
    if (dailyMode) return;
    undos++;
    notifyListeners();
  }

  void grantBomb() {
    if (dailyMode) return;
    bombs++;
    notifyListeners();
  }

  void grantShuffle() {
    if (dailyMode) return;
    shuffles++;
    notifyListeners();
  }

  void grantHint() {
    if (dailyMode) return;
    hints++;
    notifyListeners();
  }

  void revive() {
    if (dailyMode || status != GameStatus.failed) return;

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
    restartCount++;

    _board = initial;
    ring.setAll(0, _startRing);

    policeUsed = false;
    _history.clear();

    hearts = dailyMode ? hearts.clamp(1, maxHearts) : maxHearts;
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

    _refreshStatus();
    notifyListeners();
  }
}