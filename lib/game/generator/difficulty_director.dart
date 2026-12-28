import 'dart:math';

/// How hard a level feels, from a breather to an extreme level.
enum Pace {
  //     board  density window minSlots slack coins
  relief(0.0, -.06, -1, 7, 2, 0),
  easy(.15, -.03, -1, 6, 2, 0),
  medium(.5, 0, 0, 6, 2, 0),
  hard(.85, .03, 2, 4, 0, 10),
  boss(1.0, .05, 3, 3, 0, 25),
  extreme(1.0, .07, 3, 3, 0, 50);

  const Pace(this.target, this.density, this.window, this.minSlots,
      this.slack, this.bonusCoins);

  /// Which of the candidate boards to pick, from easiest (0) to hardest (1).
  final double target;

  /// Added to how full the board is.
  final double density;

  /// How much the ring order may differ from the board's solution order.
  final int window;

  /// Fewest parking slots, and spare slots beyond what the level needs.
  final int minSlots;
  final int slack;

  /// Coins for winning a level this hard.
  final int bonusCoins;

  /// Shown to the player. Easy levels need no banner.
  String? get banner => switch (this) {
        relief => 'Breather',
        hard => 'HARD LEVEL',
        boss => 'BOSS LEVEL',
        extreme => 'EXTREME LEVEL',
        _ => null,
      };
}

/// Plans the rhythm of the game: easy at the start, then waves of effort
/// and relief, with a boss at the end of each wave and an extreme level now
/// and then. Players who keep failing get easier levels, and players who
/// breeze through get harder ones. Every level stays solvable either way.
class DifficultyDirector {
  const DifficultyDirector._();

  static const _wave = [
    Pace.easy,
    Pace.medium,
    Pace.hard,
    Pace.medium,
    Pace.hard,
    Pace.relief,
    Pace.hard,
    Pace.medium,
    Pace.boss,
    Pace.relief,
  ];

  /// The planned pace for [number], before any adjustment.
  static Pace base(int number) {
    if (number <= 7) return Pace.easy;
    if (number == 8) return Pace.medium;
    final block = (number - 6) ~/ 10;
    var pace = _wave[(number - 6) % 10];
    if (pace == Pace.boss && block % 3 == 2) pace = Pace.extreme;
    // One hard level in nine turns extreme, always the same ones.
    if (pace == Pace.hard && Random(number * 7919).nextInt(9) == 0) {
      pace = Pace.extreme;
    }
    return pace;
  }

  /// [adjust] moves the pace by that many steps (negative is easier).
  static Pace paceFor(int number, {int adjust = 0}) {
    if (number <= 5) return Pace.easy;
    final index = (base(number).index + adjust).clamp(0, Pace.values.length - 1);
    return Pace.values[index.toInt()];
  }
}
