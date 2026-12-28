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
  _Snapshot(this.board, this.consumed, this.parked, this.combo);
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
    this.ring = const [],
    this.slots = 5,
    this.hints = 3,
    this.undos = 3,
    this.bombs = 1,
    this.shuffles = 1,
  })  : _board = initial,
        parked = List<int?>.filled(slots, null, growable: true);

  static const maxHearts = 3;
  final BoardState initial;
  final List<RingGroup> ring;
  int slots;
  final GameEngine engine = const GameEngine();
  final List<_Snapshot> _history = [];
  final List<LotEvent> _events = [];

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
    _history.add(_Snapshot(_board, consumed, List.of(parked), combo));
    _board = next;
    moves++;
    hintCell = null;
    if (left != null) _settle(left.colorIndex);
    _refreshStatus();
    notifyListeners();
  }

  /// A bus of [color] has just left the board.
  void _settle(int color) {
    if (ring.isEmpty) return;
    if (consumed < ring.length && ring[consumed].color == color) {
      combo++;
      bestCombo = max(bestCombo, combo);
      _events.add(LotEvent.board(color, -1, combo));
      consumed++;
    } else {
      combo = 0;
      final slot = parked.indexOf(null);
      parked[slot] = color;
      _events.add(LotEvent.park(color, slot));
    }
    // Parked buses whose colour has reached the front board at once.
    while (consumed < ring.length) {
      final want = ring[consumed].color;
      final slot = parked.indexOf(want);
      if (slot < 0) break;
      parked[slot] = null;
      combo++;
      bestCombo = max(bestCombo, combo);
      _events.add(LotEvent.board(want, slot, combo));
      consumed++;
    }
  }

  void _refreshStatus() {
    if (_board.isCleared) {
      status = GameStatus.won;
    } else if (!engine
        .validMoves(_board)
        .any((cell) => _playable(_board.arrows[cell]!))) {
      status = GameStatus.stuck;
    } else {
      status = GameStatus.playing;
    }
  }

  /// The most useful bus to point at: one the ring is waiting for.
  int? _chooseHint() {
    final options = [
      for (final cell in engine.validMoves(_board))
        if (_playable(_board.arrows[cell]!)) cell,
    ];
    if (options.isEmpty) return null;
    final matching = options
        .where((cell) => _board.arrows[cell]!.colorIndex == frontColor)
        .toList();
    if (matching.isNotEmpty) return matching.first;
    final path = LevelSolver().solve(_board);
    return path == null || path.isEmpty || !options.contains(path.first)
        ? options.first
        : path.first;
  }

  void useHint() {
    if (status != GameStatus.playing || hints <= 0) return;
    final pick = _chooseHint();
    if (pick == null) return;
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
    _events.add(LotEvent.reset(consumed, List.of(parked)));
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
    while (parked.length < slots) {
      parked.add(null);
    }
    combo = back.combo;
    hintCell = null;
    _events.add(LotEvent.reset(consumed, List.of(parked)));
    _refreshStatus();
    notifyListeners();
  }

  /// Power-up: sends any one bus away, ignoring the road. The parking rules
  /// still apply, so it can rescue a stuck board but never skips the ring.
  void useBomb(int cell) {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    final target = _board.occupant(cell);
    if (!allowed || bombs <= 0 || target == null || !_canLeave(target)) return;
    bombs--;
    _commit(
      _board.withArrows(
          _board.arrows.values.where((a) => a.cell != target.cell)),
      left: target,
    );
  }

  /// Power-up: new directions that are guaranteed solvable.
  void shuffle() {
    final allowed =
        status == GameStatus.playing || status == GameStatus.stuck;
    if (!allowed || shuffles <= 0) return;
    final next = const BoardShuffler().shuffle(_board, Random());
    if (next == null) return;
    shuffles--;
    _commit(next);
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
    _history.clear();
    hearts = maxHearts;
    moves = 0;
    consumed = 0;
    combo = 0;
    bestCombo = 0;
    parked = List<int?>.filled(slots, null, growable: true);
    hintCell = null;
    status = GameStatus.playing;
    _events.add(LotEvent.reset(0, List.of(parked)));
    notifyListeners();
  }
}
