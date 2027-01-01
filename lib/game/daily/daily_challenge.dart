
import 'package:flutter/foundation.dart';

enum DailyDifficulty {
  easy,
  medium,
  hard;

  String get label => switch (this) {
        DailyDifficulty.easy => 'Easy',
        DailyDifficulty.medium => 'Medium',
        DailyDifficulty.hard => 'Hard',
      };

  String get description => switch (this) {
        DailyDifficulty.easy => 'A relaxed daily puzzle.',
        DailyDifficulty.medium => 'A balanced challenge.',
        DailyDifficulty.hard => 'A tough test of your skills.',
      };
}

enum DailyModifier {
  standard,
  limitedMoves,
  limitedHearts;

  String get label => switch (this) {
        DailyModifier.standard => 'Standard Rules',
        DailyModifier.limitedMoves => 'Limited Moves',
        DailyModifier.limitedHearts => 'Limited Hearts',
      };

  String get description => switch (this) {
        DailyModifier.standard =>
          'Complete the puzzle using normal rules.',
        DailyModifier.limitedMoves =>
          'Complete the puzzle before your moves run out.',
        DailyModifier.limitedHearts =>
          'Complete the puzzle with only 2 hearts.',
      };
}

@immutable
class DailyChallenge {
  const DailyChallenge({
    required this.date,
    required this.dayIndex,
    required this.dateKey,
    required this.seed,
    required this.levelNumber,
    required this.difficulty,
    required this.modifier,
  });

  final DateTime date;
  final int dayIndex;
  final int dateKey;

  /// Unique deterministic seed for this calendar date.
  final int seed;

  /// Base level structure used by the generator.
  final int levelNumber;

  final DailyDifficulty difficulty;
  final DailyModifier modifier;

  static const List<DailyDifficulty> _difficultyRotation = [
    DailyDifficulty.easy,
    DailyDifficulty.medium,
    DailyDifficulty.hard,
    DailyDifficulty.easy,
    DailyDifficulty.medium,
    DailyDifficulty.hard,
    DailyDifficulty.medium,
  ];

  static const List<DailyModifier> _modifierRotation = [
    DailyModifier.standard,
    DailyModifier.limitedMoves,
    DailyModifier.limitedHearts,
    DailyModifier.limitedMoves,
    DailyModifier.standard,
    DailyModifier.limitedMoves,
    DailyModifier.limitedHearts,
  ];

  /// Creates the same challenge for the same local calendar date.
  ///
  /// A different date always receives a different seed.
  factory DailyChallenge.forDate([DateTime? value]) {
    final now = value ?? DateTime.now();

    final date = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final utcDate = DateTime.utc(
      date.year,
      date.month,
      date.day,
    );

    final dayIndex = utcDate
        .difference(DateTime.utc(2020, 1, 1))
        .inDays;

    final rotationIndex = _positiveModulo(dayIndex, 7);
    final levelIndex = _positiveModulo(dayIndex, 60);

    final dateKey = date.year * 10000 +
        date.month * 100 +
        date.day;

    // The level number may repeat after 60 days,
    // but the daily seed does not.
    final seed = dayIndex * 1000003 + 0x5F3759DF;

    return DailyChallenge(
      date: date,
      dayIndex: dayIndex,
      dateKey: dateKey,
      seed: seed,
      levelNumber: 30 + levelIndex,
      difficulty: _difficultyRotation[rotationIndex],
      modifier: _modifierRotation[rotationIndex],
    );
  }

  static int _positiveModulo(int value, int divisor) {
    return ((value % divisor) + divisor) % divisor;
  }

  int get heartLimit =>
      modifier == DailyModifier.limitedHearts ? 2 : 3;

  bool get hasMoveLimit =>
      modifier == DailyModifier.limitedMoves;

  String get title => '${difficulty.label} Daily Challenge';

  /// Move budget will be calculated later using the proven full solution.
  /// Never calculate a move limit from a guessed board size.
  int? moveLimitFor(int optimalMoves) {
    if (!hasMoveLimit || optimalMoves <= 0) {
      return null;
    }

    final extraMoves = switch (difficulty) {
      DailyDifficulty.easy =>
        (optimalMoves * 0.35).ceil().clamp(7, 1000000),
      DailyDifficulty.medium =>
        (optimalMoves * 0.25).ceil().clamp(5, 1000000),
      DailyDifficulty.hard =>
        (optimalMoves * 0.18).ceil().clamp(3, 1000000),
    };

    return optimalMoves + extraMoves;
  }
}
