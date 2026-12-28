import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

/// All ad logic lives here. Ads run on Android only; elsewhere the
/// interstitials are skipped and rewarded ads are simulated in debug builds.
class AdService {
  AdService._();
  static final instance = AdService._();

  static const firstAdLevel = 6;
  static const levelsBetweenAds = 3;
  static const minGap = Duration(minutes: 2);

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool _ready = false;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  DateTime _lastShown = DateTime.now();
  int _sinceAd = 0;

  Future<void> init() async {
    if (!supported) return;
    await WidgetsBinding.instance.endOfFrame;
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    // Consent comes before any ad request (UMP).
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => finish()),
      (_) => finish(),
    );
    await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    if (!await ConsentInformation.instance.canRequestAds()) return;
    await MobileAds.instance.initialize();
    _ready = true;
    _loadInterstitial();
    _loadRewarded();
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (error) => debugPrint('Interstitial: $error'),
      ),
    );
  }

  void _loadRewarded() {
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (error) => debugPrint('Rewarded: $error'),
      ),
    );
  }

  /// Call between levels, never during play. Shows an ad only when it is due.
  Future<void> maybeShowInterstitial(int level,
      {required bool adsRemoved}) async {
    if (adsRemoved || !_ready) return;
    _sinceAd++;
    final ad = _interstitial;
    if (level < firstAdLevel ||
        _sinceAd < levelsBetweenAds ||
        DateTime.now().difference(_lastShown) < minGap ||
        ad == null) {
      return;
    }
    _interstitial = null;
    _sinceAd = 0;
    _lastShown = DateTime.now();
    final closed = Completer<void>();
    void close(Ad ad) {
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
      _loadInterstitial();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: close,
      onAdFailedToShowFullScreenContent: (ad, _) => close(ad),
    );
    await ad.show();
    await closed.future;
  }

  /// Returns true only if the player earned the reward.
  Future<bool> showRewarded() async {
    if (!supported) return kDebugMode;
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      return false;
    }
    _rewarded = null;
    var earned = false;
    final closed = Completer<void>();
    void close(Ad ad) {
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
      _loadRewarded();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: close,
      onAdFailedToShowFullScreenContent: (ad, _) => close(ad),
    );
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    await closed.future;
    return earned;
  }
}
