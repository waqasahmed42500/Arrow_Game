import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';
import '../audio/audio_service.dart';

enum PowerUp { hint, undo, bomb, shuffle }

/// Player progress, saved to the device after every change.
class ProgressService extends ChangeNotifier {
  ProgressService._(this._prefs);

  static const _key = 'arrow_realms_progress_v1';
  final SharedPreferences _prefs;

  final Map<int, int> _stars = {};
  final Map<PowerUp, int> _items = {..._startItems};
  final Set<int> ownedThemes = {0};
  int coins = 0;
  int theme = 0;
  int claimedMilestones = 0;
  int _giftDay = 0;
  int _dailyDay = 0;
  bool haptics = true;
  bool sound = true;
  bool music = true;
  bool adsRemoved = false;

  /// The free first visit of the traffic officer has been used.
  bool policeTried = false;

  /// Levels failed in a row, and levels won with every heart in a row.
  int failStreak = 0;
  int flawlessStreak = 0;

  static const _startItems = {
    PowerUp.hint: 3,
    PowerUp.undo: 3,
    PowerUp.bomb: 1,
    PowerUp.shuffle: 1,
  };
  static const starsPerMilestone = 15;

  /// Loads saved progress. A missing or damaged save starts fresh.
  static Future<ProgressService> open() async {
    final service = ProgressService._(await SharedPreferences.getInstance());
    service._load();
    return service;
  }

  void _load() {
    final text = _prefs.getString(_key);
    if (text == null) return;
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      (data['stars'] as Map<String, dynamic>? ?? {}).forEach(
          (level, stars) => _stars[int.parse(level)] = stars as int);
      final items = data['items'] as Map<String, dynamic>? ?? {};
      for (final item in PowerUp.values) {
        _items[item] = items[item.name] as int? ?? _startItems[item]!;
      }
      ownedThemes
        ..clear()
        ..addAll((data['owned'] as List? ?? [0]).cast<int>())
        ..add(0);
      coins = data['coins'] as int? ?? 0;
      theme = data['theme'] as int? ?? 0;
      if (!ownedThemes.contains(theme) ||
          theme >= GameBackground.all.length) {
        theme = 0;
      }
      claimedMilestones = data['milestones'] as int? ?? 0;
      _giftDay = data['giftDay'] as int? ?? 0;
      _dailyDay = data['dailyDay'] as int? ?? 0;
      haptics = data['haptics'] as bool? ?? true;
      sound = data['sound'] as bool? ?? true;
      music = data['music'] as bool? ?? true;
      adsRemoved = data['adsRemoved'] as bool? ?? false;
      policeTried = data['policeTried'] as bool? ?? false;
      failStreak = data['failStreak'] as int? ?? 0;
      flawlessStreak = data['flawlessStreak'] as int? ?? 0;
      AudioService.instance.soundOn = sound;
      if (!music) AudioService.instance.setMusic(false);
    } catch (error) {
      debugPrint('Saved progress could not be read: $error');
    }
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _prefs.setString(
      _key,
      jsonEncode({
        'stars': _stars.map((level, stars) => MapEntry('$level', stars)),
        'items': _items.map((item, count) => MapEntry(item.name, count)),
        'owned': ownedThemes.toList(),
        'coins': coins,
        'theme': theme,
        'milestones': claimedMilestones,
        'giftDay': _giftDay,
        'dailyDay': _dailyDay,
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

  int get unlocked =>
      _stars.keys.fold(0, (max, n) => n > max ? n : max) + 1;
  int get totalStars => _stars.values.fold(0, (sum, s) => sum + s);
  bool get giftReady => _giftDay != today;
  bool get dailyDone => _dailyDay == today;
  bool get milestoneReady =>
      totalStars ~/ starsPerMilestone > claimedMilestones;
  BoxDecoration get background => GameBackground.all[theme].decoration;

  int starsFor(int level) => _stars[level] ?? 0;
  int count(PowerUp item) => _items[item]!;

  void record(int level, int stars) {
    final old = starsFor(level);
    if (stars <= old) return;
    if (old == 0) coins += 20;
    _stars[level] = stars;
    notifyListeners();
  }

  void saveItems(Map<PowerUp, int> left) {
    if (left.entries.every((e) => _items[e.key] == e.value)) return;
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

  /// Selects a theme, buying it first if needed.
  bool chooseTheme(int index) {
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

  void claimDaily() {
    if (dailyDone) return;
    _dailyDay = today;
    coins += 50;
    notifyListeners();
  }

  /// Steps to move the next level's pace: easier after repeated failures,
  /// harder after a run of flawless wins.
  int get paceAdjust => failStreak >= 2 ? -1 : (flawlessStreak >= 3 ? 1 : 0);

  void noteWin({required int heartsLeft, required bool assisted}) {
    failStreak = 0;
    flawlessStreak = heartsLeft >= 3 && !assisted ? flawlessStreak + 1 : 0;
    notifyListeners();
  }

  void noteFail() {
    failStreak++;
    flawlessStreak = 0;
    notifyListeners();
  }

  void addCoins(int amount) {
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
    _items.addAll(_startItems);
    ownedThemes
      ..clear()
      ..add(0);
    coins = theme = claimedMilestones = _giftDay = _dailyDay = 0;
    failStreak = flawlessStreak = 0;
    notifyListeners();
  }
}