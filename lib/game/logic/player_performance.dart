
/// A snapshot of one completed or failed level.
class LevelPerformance {
  const LevelPerformance({
    required this.level,
    required this.durationSeconds,
    required this.expectedDurationSeconds,
    required this.attempts,
    required this.restarts,
    required this.blockedMoves,
    required this.parkingFullEvents,
    required this.hintsUsed,
    required this.undosUsed,
    required this.bombsUsed,
    required this.shufflesUsed,
    required this.officerUsed,
    required this.heartsRemaining,
    required this.completed,
  });

  final int level;
  final int durationSeconds;
  final int expectedDurationSeconds;
  final int attempts;
  final int restarts;
  final int blockedMoves;
  final int parkingFullEvents;
  final int hintsUsed;
  final int undosUsed;
  final int bombsUsed;
  final int shufflesUsed;
  final bool officerUsed;
  final int heartsRemaining;
  final bool completed;

  int get totalPowerUpsUsed =>
      hintsUsed + undosUsed + bombsUsed + shufflesUsed;

  Map<String, dynamic> toJson() => {
        'level': level,
        'durationSeconds': durationSeconds,
        'expectedDurationSeconds': expectedDurationSeconds,
        'attempts': attempts,
        'restarts': restarts,
        'blockedMoves': blockedMoves,
        'parkingFullEvents': parkingFullEvents,
        'hintsUsed': hintsUsed,
        'undosUsed': undosUsed,
        'bombsUsed': bombsUsed,
        'shufflesUsed': shufflesUsed,
        'officerUsed': officerUsed,
        'heartsRemaining': heartsRemaining,
        'completed': completed,
      };

  factory LevelPerformance.fromJson(Map<String, dynamic> json) {
    int readInt(String key, [int fallback = 0]) {
      final value = json[key];
      return value is num ? value.toInt() : fallback;
    }

    return LevelPerformance(
      level: readInt('level', 1),
      durationSeconds: readInt('durationSeconds'),
      expectedDurationSeconds:
          readInt('expectedDurationSeconds', 180).clamp(30, 3600),
      attempts: readInt('attempts', 1).clamp(1, 100),
      restarts: readInt('restarts'),
      blockedMoves: readInt('blockedMoves'),
      parkingFullEvents: readInt('parkingFullEvents'),
      hintsUsed: readInt('hintsUsed'),
      undosUsed: readInt('undosUsed'),
      bombsUsed: readInt('bombsUsed'),
      shufflesUsed: readInt('shufflesUsed'),
      officerUsed: json['officerUsed'] == true,
      heartsRemaining: readInt('heartsRemaining').clamp(0, 3),
      completed: json['completed'] == true,
    );
  }
}
