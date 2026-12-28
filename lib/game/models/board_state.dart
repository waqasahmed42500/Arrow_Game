import 'arrow.dart';

/// Immutable snapshot of a board. Every move creates a new one.
class BoardState {
  BoardState({
    required this.rows,
    required this.columns,
    required Iterable<Arrow> arrows,
    this.walls = const {},
    this.holes = const {},
    int? total,
  })  : arrows = Map.unmodifiable({for (final a in arrows) a.cell: a}),
        total = total ?? arrows.length;

  final int rows;
  final int columns;

  /// Vehicles by head cell.
  final Map<int, Arrow> arrows;

  /// Crates that block the road.
  final Set<int> walls;

  /// Cells outside the level's shape. Nothing is drawn or parked there,
  /// and vehicles drive across them freely.
  final Set<int> holes;

  /// Number of vehicles the level started with.
  final int total;

  late final Map<int, Arrow> _occupied = {
    for (final a in arrows.values)
      for (final c in a.footprint(columns)) c: a,
  };

  /// The vehicle covering [cell], if any.
  Arrow? occupant(int cell) => _occupied[cell];

  int get cleared => total - arrows.length;
  bool get isCleared => arrows.isEmpty;

  BoardState withArrows(Iterable<Arrow> next) => BoardState(
        rows: rows,
        columns: columns,
        arrows: next,
        walls: walls,
        holes: holes,
        total: total,
      );
}
