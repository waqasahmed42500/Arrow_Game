/// A group of passengers waiting on the ring. Any bus of the same colour
/// can pick the group up when it reaches the front.
class RingGroup {
  const RingGroup(this.color, this.size);
  final int color;
  final int size;
}

enum LotEventType { park, board, reset }

/// Describes what just happened at the parking lot, so the screen can
/// animate it. The game rules are already settled when an event is made.
class LotEvent {
  const LotEvent.park(this.color, this.slot)
      : type = LotEventType.park,
        combo = 0,
        consumed = 0,
        parked = const [];

  /// [slot] is -1 when a bus drove straight in from the board.
  /// [combo] counts boardings in a row without anyone having to park.
  const LotEvent.board(this.color, this.slot, [this.combo = 1])
      : type = LotEventType.board,
        consumed = 0,
        parked = const [];

  const LotEvent.reset(this.consumed, this.parked)
      : type = LotEventType.reset,
        color = 0,
        slot = -1,
        combo = 0;

  final LotEventType type;
  final int color;
  final int slot;
  final int combo;
  final int consumed;
  final List<int?> parked;
}
