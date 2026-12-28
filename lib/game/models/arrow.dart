enum Direction {
  up(-1, 0),
  right(0, 1),
  down(1, 0),
  left(0, -1);

  const Direction(this.dr, this.dc);
  final int dr;
  final int dc;

  Direction get clockwise => Direction.values[(index + 1) % 4];
}

/// normal: exits when the road is clear.
/// locked: needs [Arrow.unlockAfter] vehicles cleared first.
/// chain: needs the vehicle with id [Arrow.needsId] cleared first.
/// ice: first tap breaks the ice.
/// switcher: turns clockwise whenever another vehicle exits (cars only).
/// bomb: on exit, turns the neighbouring cars clockwise (cars only).
enum ArrowType { normal, locked, chain, ice, switcher, bomb }

/// One vehicle. [cell] is its front (head) cell; a vehicle of [length] 2 or
/// 3 fills the cells behind the head. The old class name is kept so the
/// engine, solver and generator keep their APIs.
class Arrow {
  const Arrow({
    required this.id,
    required this.cell,
    required this.direction,
    this.type = ArrowType.normal,
    this.unlockAfter = 0,
    this.needsId,
    this.iced = false,
    this.colorIndex = 0,
    this.length = 1,
  });

  final int id;

  /// Head cell: row * columns + column.
  final int cell;
  final Direction direction;
  final ArrowType type;
  final int unlockAfter;
  final int? needsId;
  final bool iced;
  final int colorIndex;
  final int length;

  /// Every cell this vehicle covers, head first.
  Iterable<int> footprint(int columns) sync* {
    final step = direction.dr * columns + direction.dc;
    for (var k = 0; k < length; k++) {
      yield cell - k * step;
    }
  }

  /// The same vehicle driving the other way. Cars may face any direction;
  /// long vehicles may only reverse, and then their head is the old tail.
  Arrow? facing(Direction d, int columns) {
    if (length == 1) return copyWith(direction: d);
    if (d == direction) return this;
    if (d.index != (direction.index + 2) % 4) return null;
    final step = direction.dr * columns + direction.dc;
    return copyWith(direction: d, cell: cell - (length - 1) * step);
  }

  Arrow copyWith({Direction? direction, bool? iced, int? cell}) => Arrow(
        id: id,
        cell: cell ?? this.cell,
        direction: direction ?? this.direction,
        type: type,
        unlockAfter: unlockAfter,
        needsId: needsId,
        iced: iced ?? this.iced,
        colorIndex: colorIndex,
        length: length,
      );
}
