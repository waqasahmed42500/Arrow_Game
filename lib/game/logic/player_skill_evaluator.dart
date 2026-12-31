
import 'player_performance.dart';

enum PlayerSkill {
  struggling,
  learning,
  comfortable,
  expert,
}

class SkillEvaluation {
  const SkillEvaluation({
    required this.skill,
    required this.score,
    required this.paceAdjustment,
    required this.levelsEvaluated,
  });

  final PlayerSkill skill;

  /// Performance score from 0 to 100.
  final double score;

  /// Applied to the existing DifficultyDirector pace.
  /// Negative = easier, positive = harder.
  final int paceAdjustment;

  final int levelsEvaluated;
}

class PlayerSkillEvaluator {
  const PlayerSkillEvaluator();

  static const int evaluationWindow = 5;
  static const int minimumSamples = 3;

  /// Evaluates recent performance. Newer levels receive greater weight.
  SkillEvaluation evaluate(List<LevelPerformance> history) {
    final recent = history.length <= evaluationWindow
        ? history
        : history.sublist(history.length - evaluationWindow);

    if (recent.length < minimumSamples) {
      return SkillEvaluation(
        skill: PlayerSkill.learning,
        score: 60,
        paceAdjustment: 0,
        levelsEvaluated: recent.length,
      );
    }

    var weightedTotal = 0.0;
    var totalWeight = 0.0;

    for (var i = 0; i < recent.length; i++) {
      final weight = (i + 1).toDouble();
      weightedTotal += _scoreLevel(recent[i]) * weight;
      totalWeight += weight;
    }

    final score = (weightedTotal / totalWeight).clamp(0.0, 100.0);

    final PlayerSkill skill;
    final int adjustment;

    if (score < 35) {
      skill = PlayerSkill.struggling;
      adjustment = -2;
    } else if (score < 52) {
      skill = PlayerSkill.learning;
      adjustment = -1;
    } else if (score < 82) {
      skill = PlayerSkill.comfortable;
      adjustment = 0;
    } else {
      skill = PlayerSkill.expert;
      adjustment = 1;
    }

    return SkillEvaluation(
      skill: skill,
      score: score,
      paceAdjustment: adjustment,
      levelsEvaluated: recent.length,
    );
  }

  double _scoreLevel(LevelPerformance p) {
    var score = 72.0;

    if (!p.completed) {
      score -= 32;
    } else {
      score += 12;

      if (p.heartsRemaining >= 3) {
        score += 8;
      } else if (p.heartsRemaining == 2) {
        score += 3;
      } else if (p.heartsRemaining == 0) {
        score -= 12;
      }
    }

    // Repeated attempts are a stronger struggle signal than one failure.
    score -= (p.attempts - 1).clamp(0, 5) * 7.0;
    score -= p.restarts.clamp(0, 4) * 5.0;

    // Blocked moves indicate difficulty understanding the board.
    score -= p.blockedMoves.clamp(0, 12) * 1.5;

    // Parking congestion is an important signal in this game.
    score -= p.parkingFullEvents.clamp(0, 5) * 3.0;

    // Compare time with the expected time for this level.
    final expected = p.expectedDurationSeconds.clamp(30, 3600);
    final actual = p.durationSeconds.clamp(1, 7200);
    final ratio = actual / expected;

    if (p.completed) {
      if (ratio < 0.65) {
        score += 8;
      } else if (ratio < 1.0) {
        score += 5;
      } else if (ratio > 2.5) {
        score -= 8;
      } else if (ratio > 1.7) {
        score -= 4;
      }
    }

    // Power-ups are not automatically treated as poor performance.
    // They only cause a small reduction when several are needed together.
    final assistance = p.totalPowerUpsUsed + (p.officerUsed ? 1 : 0);
    if (assistance >= 5) {
      score -= 5;
    } else if (assistance >= 3) {
      score -= 2;
    }

    return score.clamp(0.0, 100.0);
  }
}
