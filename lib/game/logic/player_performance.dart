
/// A compact performance record for one completed normal level.
class LevelPerformance {
  const LevelPerformance({
    required this.levelNumber,
    required this.durationSeconds,
    required this.expectedDurationSeconds,
    this.failedAttempts = 0,
    this.restarts = 0,
    this.blockedMoves = 0,
    this.parkingFullEvents = 0,
    this.hintsUsed = 0,
    this.undosUsed = 0,
    this.bombsUsed = 0,
    this.shufflesUsed = 0,
    this.trafficOfficerUsed = false,
    this.heartsRemaining = 3,
    this.completed = true,
    this.assisted = false,
    this.recordedAtEpochMs = 0,
  });

  final int levelNumber;
  final int durationSeconds;
  final int expectedDurationSeconds;

  final int failedAttempts;
  final int restarts;
  final int blockedMoves;
  final int parkingFullEvents;

  final int hintsUsed;
  final int undosUsed;
  final int bombsUsed;
  final int shufflesUsed;
  final bool trafficOfficerUsed;

  final int heartsRemaining;
  final bool completed;
  final bool assisted;
  final int recordedAtEpochMs;

  Map<String, dynamic> toJson() => {
        'levelNumber': levelNumber,
        'durationSeconds': durationSeconds,
        'expectedDurationSeconds': expectedDurationSeconds,
        'failedAttempts': failedAttempts,
        'restarts': restarts,
        'blockedMoves': blockedMoves,
        'parkingFullEvents': parkingFullEvents,
        'hintsUsed': hintsUsed,
        'undosUsed': undosUsed,
        'bombsUsed': bombsUsed,
        'shufflesUsed': shufflesUsed,
        'trafficOfficerUsed': trafficOfficerUsed,
        'heartsRemaining': heartsRemaining,
        'completed': completed,
        'assisted': assisted,
        'recordedAtEpochMs': recordedAtEpochMs,
      };

  factory LevelPerformance.fromJson(Map<String, dynamic> json) {
    int readInt(String key, [int fallback = 0]) =>
        (json[key] as num?)?.toInt() ?? fallback;

    bool readBool(String key, [bool fallback = false]) =>
        json[key] as bool? ?? fallback;

    return LevelPerformance(
      levelNumber: readInt('levelNumber', 1),
      durationSeconds: readInt('durationSeconds'),
      expectedDurationSeconds: readInt('expectedDurationSeconds', 60),
      failedAttempts: readInt('failedAttempts'),
      restarts: readInt('restarts'),
      blockedMoves: readInt('blockedMoves'),
      parkingFullEvents: readInt('parkingFullEvents'),
      hintsUsed: readInt('hintsUsed'),
      undosUsed: readInt('undosUsed'),
      bombsUsed: readInt('bombsUsed'),
      shufflesUsed: readInt('shufflesUsed'),
      trafficOfficerUsed: readBool('trafficOfficerUsed'),
      heartsRemaining: readInt('heartsRemaining', 3),
      completed: readBool('completed', true),
      assisted: readBool('assisted'),
      recordedAtEpochMs: readInt('recordedAtEpochMs'),
    );
  }
}
