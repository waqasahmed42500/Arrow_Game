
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

  const Pace(
    this.target,
    this.density,
    this.window,
    this.minSlots,
    this.slack,
    this.bonusCoins,
  );

  /// Which candidate board to pick, from easiest (0) to hardest (1).
  final double target;

  /// Added to how full the board is.
  final double density;

  /// How much the ring order may differ from the board solution order.
  final int window;

  /// Fewest parking slots and spare slots beyond what the level needs.
  final int minSlots;
  final int slack;

  /// Coins awarded for winning a level this hard.
  final int bonusCoins;

  String? get banner => switch (this) {
        relief => 'Breather',
        hard => 'HARD LEVEL',
        boss => 'BOSS LEVEL',
        extreme => 'EXTREME LEVEL',
        _ => null,
      };
}

/// Plans the game's difficulty rhythm and applies gradual player-skill
/// adjustments to upcoming levels.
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

  /// Original progression rhythm.
  static Pace base(int number) {
    if (number <= 7) return Pace.easy;
    if (number == 8) return Pace.medium;

    final block = (number - 6) ~/ 10;
    var pace = _wave[(number - 6) % 10];

    if (pace == Pace.boss && block % 3 == 2) {
      pace = Pace.extreme;
    }

    // Deterministic variation: the same level always has the same base pace.
    if (pace == Pace.hard && Random(number * 7919).nextInt(9) == 0) {
      pace = Pace.extreme;
    }

    return pace;
  }

  /// Returns the pace for the requested level.
  ///
  /// Negative adjustment makes the level easier.
  /// Positive adjustment makes it harder.
  ///
  /// Adjustment is intentionally bounded so that player skill can refine
  /// progression without completely replacing the designed level rhythm.
  static Pace paceFor(int number, {int adjust = 0}) {
    if (number <= 5) return Pace.easy;

    final safeAdjustment = adjust.clamp(-2, 1);
    final baseIndex = base(number).index;

    final adjustedIndex = (baseIndex + safeAdjustment).clamp(
      Pace.relief.index,
      Pace.extreme.index,
    );

    return Pace.values[adjustedIndex];
  }

  /// Exposes the exact adjustment range used by the adaptive system.
  static int clampAdjustment(int adjustment) {
    return adjustment.clamp(-2, 1);
  }

  /// Returns true when the level should use the player's adaptive profile.
  static bool shouldAdapt(int number) => number > 5;
}
