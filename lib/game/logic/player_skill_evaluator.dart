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
  final double score;
  final int paceAdjustment;
  final int levelsEvaluated;
}

class PlayerSkillEvaluator {
  const PlayerSkillEvaluator();

  static const int evaluationWindow = 5;
  static const int minimumSamples = 3;

  /// Evaluates the latest completed levels.
  /// History must be ordered oldest to newest.
  SkillEvaluation evaluate(List<LevelPerformance> history) {
    final completed = history
        .where((level) => level.completed)
        .toList(growable: false);

    final recent = completed.length <= evaluationWindow
        ? completed
        : completed.sublist(completed.length - evaluationWindow);

    if (recent.length < minimumSamples) {
      return SkillEvaluation(
        skill: PlayerSkill.learning,
        score: 60.0,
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

    final score = (weightedTotal / totalWeight)
        .clamp(0.0, 100.0)
        .toDouble();

    final PlayerSkill skill;
    final int adjustment;

    if (score < 35) {
      skill = PlayerSkill.struggling;
      adjustment = -2;
    } else if (score < 52) {
      skill = PlayerSkill.learning;
      adjustment = -1;
    } else if (score < 86) {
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
    // A clean win scores about 80; only clean and quick play reaches expert.
    var score = 60.0;

    if (p.completed) {
      score += 12;

      if (p.heartsRemaining >= 3) {
        score += 8;
      } else if (p.heartsRemaining == 2) {
        score += 3;
      } else if (p.heartsRemaining == 0) {
        score -= 12;
      }
    } else {
      score -= 32;
    }

    // Failed attempts before eventual completion.
    score -= p.failedAttempts.clamp(0, 5) * 7.0;

    // Repeated restarts are a strong struggle signal.
    score -= p.restarts.clamp(0, 4) * 5.0;

    // Blocked moves and parking congestion.
    score -= p.blockedMoves.clamp(0, 12) * 1.5;
    score -= p.parkingFullEvents.clamp(0, 5) * 3.0;

    // Compare actual duration with estimated level duration.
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

    // Power-ups are not proof of low skill.
    // Only a high combined usage causes a small penalty.
    final assistance = p.hintsUsed +
        p.undosUsed +
        p.bombsUsed +
        p.shufflesUsed +
        (p.trafficOfficerUsed ? 1 : 0);

    if (assistance >= 5) {
      score -= 5;
    } else if (assistance >= 3) {
      score -= 2;
    }

    // Ad-assisted completion is not treated as normal skill evidence.
    if (p.assisted) {
      score -= 2;
    }

    return score.clamp(0.0, 100.0).toDouble();
  }
}