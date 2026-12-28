import '../models/arrow.dart';

/// A vehicle and the direction it must have at the moment it exits.
class PlannedArrow {
  const PlannedArrow(this.arrow, this.exitDirection);
  final Arrow arrow;
  final Direction exitDirection;
}

/// Turns a planned solution order into starting directions by undoing the
/// rotations that switch and bomb effects will cause. Only cars rotate.
List<Arrow> compose(List<PlannedArrow> order, int columns) {
  bool touches(int a, int b) =>
      (a ~/ columns - b ~/ columns).abs() + (a % columns - b % columns).abs() ==
      1;

  return [
    for (var k = 0; k < order.length; k++)
      () {
        final arrow = order[k].arrow;
        var turns = arrow.type == ArrowType.switcher ? k : 0;
        if (arrow.length == 1) {
          turns += order
              .take(k)
              .where((p) =>
                  p.arrow.type == ArrowType.bomb &&
                  touches(p.arrow.cell, arrow.cell))
              .length;
        }
        final index = (order[k].exitDirection.index - turns) % 4;
        return arrow.copyWith(direction: Direction.values[index]);
      }(),
  ];
}
