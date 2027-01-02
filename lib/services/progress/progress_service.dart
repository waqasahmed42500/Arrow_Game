import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';
import '../../game/logic/player_performance.dart';
import '../../game/logic/player_skill_evaluator.dart';
import '../audio/audio_service.dart';

enum PowerUp { hint, undo, bomb, shuffle }

class ProgressService extends ChangeNotifier {
  ProgressService._(this._prefs);

  static const _key = 'arrow_realms_progress_v1';
  static const _performanceKey = 'arrow_realms_performance_v1';
  static const _maxPerformanceRecords = 30;

  static const Map<int, int> dailyMilestoneRewards = {
    3: 50,
    7: 150,
    14: 350,
    30: 1000,
  };

  final SharedPreferences _prefs;

  final Map<int, int> _stars = {};
  final Map<PowerUp, int> _items = {..._startItems};
  final Set<int> ownedThemes = {0};
  final List<LevelPerformance> _performanceHistory = [];

  final Set<int> _claimedDailyMilestones = {};

  int coins = 0;
  int theme = 0;
  int claimedMilestones = 0;
  int _giftDay = 0;
  int _dailyDay = 0;

  int _dailyStreak = 0;
  int _bestDailyStreak = 0;

  bool haptics = true;
  bool sound = true;
  bool music = true;
  bool adsRemoved = false;
  bool policeTried = false;

  int failStreak = 0;
  int flawlessStreak = 0;

  static const _startItems = {
    PowerUp.hint: 3,
    PowerUp.undo: 3,
    PowerUp.bomb: 1,
    PowerUp.shuffle: 1,
  };

  static const starsPerMilestone = 15;
  static const _skillEvaluator = PlayerSkillEvaluator();

  static Future<ProgressService> open() async {
    final service = ProgressService._(
      await SharedPreferences.getInstance(),
    );
    service._load();
    return service;
  }

  void _load() {
    final text = _prefs.getString(_key);

    if (text != null) {
      try {
        final data = jsonDecode(text) as Map<String, dynamic>;

        (data['stars'] as Map<String, dynamic>? ?? {}).forEach(
          (level, stars) {
            _stars[int.parse(level)] = (stars as num).toInt();
          },
        );

        final items = data['items'] as Map<String, dynamic>? ?? {};

        for (final item in PowerUp.values) {
          _items[item] =
              (items[item.name] as num?)?.toInt() ?? _startItems[item]!;
        }

        ownedThemes
          ..clear()
          ..addAll((data['owned'] as List? ?? [0]).cast<int>())
          ..add(0);

        coins = (data['coins'] as num?)?.toInt() ?? 0;
        theme = (data['theme'] as num?)?.toInt() ?? 0;

        if (!ownedThemes.contains(theme) ||
            theme >= GameBackground.all.length ||
            theme < 0) {
          theme = 0;
        }

        claimedMilestones =
            (data['milestones'] as num?)?.toInt() ?? 0;

        _giftDay = (data['giftDay'] as num?)?.toInt() ?? 0;
        _dailyDay = (data['dailyDay'] as num?)?.toInt() ?? 0;

        _dailyStreak =
            (data['dailyStreak'] as num?)?.toInt() ?? 0;

        _bestDailyStreak =
            (data['bestDailyStreak'] as num?)?.toInt() ?? 0;

        _claimedDailyMilestones
          ..clear()
          ..addAll(
            (data['claimedDailyMilestones'] as List? ?? [])
                .map((value) => (value as num).toInt()),
          );

        haptics = data['haptics'] as bool? ?? true;
        sound = data['sound'] as bool? ?? true;
        music = data['music'] as bool? ?? true;
        adsRemoved = data['adsRemoved'] as bool? ?? false;

        policeTried = data['policeTried'] as bool? ?? false;
        failStreak = (data['failStreak'] as num?)?.toInt() ?? 0;
        flawlessStreak =
            (data['flawlessStreak'] as num?)?.toInt() ?? 0;

        AudioService.instance.soundOn = sound;
        if (!music) AudioService.instance.setMusic(false);
      } catch (error) {
        debugPrint('Saved progress could not be read: $error');
      }
    }

    _loadPerformance();
  }

  void _loadPerformance() {
    final text = _prefs.getString(_performanceKey);
    if (text == null) return;

    try {
      final decoded = jsonDecode(text);
      if (decoded is! List) return;

      final records = <LevelPerformance>[];

      for (final item in decoded) {
        if (item is! Map) continue;

        try {
          records.add(
            LevelPerformance.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        } catch (error) {
          debugPrint('Skipping invalid performance record: $error');
        }
      }

      records.sort(
        (a, b) => a.recordedAtEpochMs.compareTo(b.recordedAtEpochMs),
      );

      _performanceHistory
        ..clear()
        ..addAll(records);

      if (_performanceHistory.length > _maxPerformanceRecords) {
        _performanceHistory.removeRange(
          0,
          _performanceHistory.length - _maxPerformanceRecords,
        );
      }
    } catch (error) {
      debugPrint('Performance history could not be read: $error');
      _performanceHistory.clear();
    }
  }

  void _savePerformance() {
    _prefs.setString(
      _performanceKey,
      jsonEncode(
        _performanceHistory.map((item) => item.toJson()).toList(),
      ),
    );
  }

  @override
  void notifyListeners() {
    super.notifyListeners();

    _prefs.setString(
      _key,
      jsonEncode({
        'stars': _stars.map(
          (level, stars) => MapEntry('$level', stars),
        ),
        'items': _items.map(
          (item, count) => MapEntry(item.name, count),
        ),
        'owned': ownedThemes.toList(),
        'coins': coins,
        'theme': theme,
        'milestones': claimedMilestones,
        'giftDay': _giftDay,
        'dailyDay': _dailyDay,
        'dailyStreak': _dailyStreak,
        'bestDailyStreak': _bestDailyStreak,
        'claimedDailyMilestones': _claimedDailyMilestones.toList(),
        'haptics': haptics,
        'sound': sound,
        'music': music,
        'adsRemoved': adsRemoved,
        'policeTried': policeTried,
        'failStreak': failStreak,
        'flawlessStreak': flawlessStreak,
      }),
    );
  }

  static int get today {
    final now = DateTime.now();
    return now.year * 10000 + now.month * 100 + now.day;
  }

  static int _dayDifference(int older, int newer) {
    // UTC, so that a 23 hour day at a clock change still counts as a day.
    final oldDate = DateTime.utc(
      older ~/ 10000,
      (older ~/ 100) % 100,
      older % 100,
    );

    final newDate = DateTime.utc(
      newer ~/ 10000,
      (newer ~/ 100) % 100,
      newer % 100,
    );

    return newDate.difference(oldDate).inDays;
  }

  int get unlocked =>
      _stars.keys.fold(0, (max, n) => n > max ? n : max) + 1;

  int get totalStars =>
      _stars.values.fold(0, (sum, s) => sum + s);

  bool get giftReady => _giftDay != today;
  bool get dailyDone => _dailyDay == today;

  int get dailyStreak {
    if (_dailyDay == 0) return 0;

    final difference = _dayDifference(_dailyDay, today);

    return difference <= 1 ? _dailyStreak : 0;
  }

  int get bestDailyStreak => _bestDailyStreak;

  int get nextDailyMilestone {
    for (final milestone in dailyMilestoneRewards.keys) {
      if (!_claimedDailyMilestones.contains(milestone) &&
          dailyStreak < milestone) {
        return milestone;
      }
    }

    return 0;
  }

  int get dailyMilestoneProgress {
    final next = nextDailyMilestone;
    if (next == 0) return 30;
    return dailyStreak.clamp(0, next);
  }

  int get dailyMilestoneReward =>
      dailyMilestoneRewards[nextDailyMilestone] ?? 0;

  bool get milestoneReady =>
      totalStars ~/ starsPerMilestone > claimedMilestones;

  BoxDecoration get background =>
      GameBackground.all[theme].decoration;

  int starsFor(int level) => _stars[level] ?? 0;

  int count(PowerUp item) => _items[item]!;

  List<LevelPerformance> get performanceHistory =>
      List.unmodifiable(_performanceHistory);

  SkillEvaluation get skillEvaluation =>
      _skillEvaluator.evaluate(_performanceHistory);

  int get paceAdjust {
    // Losing right now matters more than old wins: the history holds only
    // finished levels, so it cannot see that the player is stuck.
    if (failStreak >= 4) return -2;
    if (failStreak >= 2) return -1;

    if (_performanceHistory.length >=
        PlayerSkillEvaluator.minimumSamples) {
      return skillEvaluation.paceAdjustment;
    }

    if (flawlessStreak >= 3) return 1;

    return 0;
  }

  void recordLevelPerformance(LevelPerformance performance) {
    if (performance.levelNumber <= 5 || !performance.completed) {
      return;
    }

    _performanceHistory.removeWhere(
      (item) => item.levelNumber == performance.levelNumber,
    );

    _performanceHistory.add(performance);

    if (_performanceHistory.length > _maxPerformanceRecords) {
      _performanceHistory.removeRange(
        0,
        _performanceHistory.length - _maxPerformanceRecords,
      );
    }

    _savePerformance();
    notifyListeners();
  }

  void resetPerformanceHistory() {
    _performanceHistory.clear();
    _savePerformance();
    notifyListeners();
  }

  void record(int level, int stars) {
    final old = starsFor(level);
    if (stars <= old) return;

    if (old == 0) coins += 20;

    _stars[level] = stars;
    notifyListeners();
  }

  void saveItems(Map<PowerUp, int> left) {
    if (left.entries.every((e) => _items[e.key] == e.value)) {
      return;
    }

    _items.addAll(left);
    notifyListeners();
  }

  bool buy(PowerUp item, int price) {
    if (coins < price) return false;

    coins -= price;
    _items[item] = count(item) + 1;

    AudioService.instance.play(Sfx.coin);
    notifyListeners();

    return true;
  }

  bool chooseTheme(int index) {
    if (index < 0 || index >= GameBackground.all.length) {
      return false;
    }

    if (!ownedThemes.contains(index)) {
      final price = GameBackground.all[index].price;
      if (coins < price) return false;

      coins -= price;
      ownedThemes.add(index);
    }

    theme = index;
    notifyListeners();

    return true;
  }

  void claimGift() {
    if (!giftReady) return;

    _giftDay = today;
    coins += 25;

    AudioService.instance.play(Sfx.coin);
    notifyListeners();
  }

  void claimMilestone() {
    if (!milestoneReady) return;

    claimedMilestones++;
    coins += 100;

    AudioService.instance.play(Sfx.coin);
    notifyListeners();
  }

  /// Call only after the complete daily puzzle has been won.
  ///
  /// Grants the base reward once per calendar day.
  /// Streak milestone bonuses are automatically granted once.
  /// [day] is the date of the solved puzzle (yyyymmdd), which is not today
  /// if the player finished it after midnight.
  void claimDaily([int? day]) {
    final completedToday = day ?? today;
    if (_dailyDay == completedToday) return;

    if (_dailyDay == 0) {
      _dailyStreak = 1;
    } else {
      final difference = _dayDifference(
        _dailyDay,
        completedToday,
      );

      if (difference == 1) {
        _dailyStreak++;
      } else if (difference > 1) {
        _dailyStreak = 1;
      } else {
        return;
      }
    }

    _dailyDay = completedToday;

    coins += 50;

    final milestoneReward =
        dailyMilestoneRewards[_dailyStreak];

    if (milestoneReward != null &&
        _claimedDailyMilestones.add(_dailyStreak)) {
      coins += milestoneReward;
    }

    if (_dailyStreak > _bestDailyStreak) {
      _bestDailyStreak = _dailyStreak;
    }

    AudioService.instance.play(Sfx.coin);
    notifyListeners();
  }

  void noteWin({
    required int heartsLeft,
    required bool assisted,
  }) {
    failStreak = 0;

    flawlessStreak =
        heartsLeft >= 3 && !assisted ? flawlessStreak + 1 : 0;

    notifyListeners();
  }

  void noteFail() {
    failStreak++;
    flawlessStreak = 0;

    notifyListeners();
  }

  void addCoins(int amount) {
    if (amount <= 0) return;

    coins += amount;

    AudioService.instance.play(Sfx.coin);
    notifyListeners();
  }

  void setAdsRemoved(bool value) {
    adsRemoved = value;
    notifyListeners();
  }

  void setPoliceTried() {
    policeTried = true;
    notifyListeners();
  }

  void setSound(bool value) {
    sound = AudioService.instance.soundOn = value;
    notifyListeners();
  }

  void setMusic(bool value) {
    music = value;
    AudioService.instance.setMusic(value);
    notifyListeners();
  }

  void setHaptics(bool value) {
    haptics = value;
    notifyListeners();
  }

  void reset() {
    _stars.clear();

    _items
      ..clear()
      ..addAll(_startItems);

    ownedThemes
      ..clear()
      ..add(0);

    _claimedDailyMilestones.clear();

    coins = theme = claimedMilestones = _giftDay = _dailyDay = 0;
    _dailyStreak = _bestDailyStreak = 0;

    failStreak = flawlessStreak = 0;

    policeTried = false;
    haptics = true;
    sound = true;
    music = true;
    // adsRemoved is kept: it was paid for and is not game progress.

    _performanceHistory.clear();
    _savePerformance();

    AudioService.instance.soundOn = true;
    AudioService.instance.setMusic(true);

    notifyListeners();
  }
}