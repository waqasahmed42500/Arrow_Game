import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

/// Each name matches a file in assets/sounds.
enum Sfx { tap, exit, error, coin, win, fail, whistle }

class AudioService with WidgetsBindingObserver {
  AudioService._();
  static final instance = AudioService._();

  bool soundOn = true;
  bool _musicOn = true;
  bool _playing = false;
  int _next = 0;
  final List<AudioPlayer> _effects = [];
  AudioPlayer? _music;
  AudioPlayer? _voice;
  static const _musicVolume = .35;

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      // Effects must not stop the background music on Android.
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ));
    } catch (error) {
      debugPrint('Audio setup failed: $error');
    }
  }

  Future<void> play(Sfx sfx, {double rate = 1}) async {
    // Browsers allow audio only after a tap, so music starts here.
    _startMusic();
    if (!soundOn) return;
    if (_effects.length < 4) _effects.add(AudioPlayer());
    final player = _effects[_next++ % _effects.length];
    try {
      await player.stop();
      await player.setPlaybackRate(rate);
      await player.play(AssetSource('sounds/${sfx.name}.wav'));
    } catch (error) {
      debugPrint('Sound failed: $error');
    }
  }

  /// Plays voice_[name].mp3. Only one person talks at a time, and the music
  /// is turned down while they do.
  Future<void> speak(String name) async {
    if (!soundOn) return;
    try {
      var player = _voice;
      if (player == null) {
        player = _voice = AudioPlayer();
        player.onPlayerComplete
            .listen((_) => _music?.setVolume(_musicVolume));
      }
      await player.stop();
      await _music?.setVolume(.12);
      await player.play(AssetSource('sounds/voice_$name.mp3'));
    } catch (error) {
      _music?.setVolume(_musicVolume);
      debugPrint('Voice failed: $error');
    }
  }

  void hush() {
    _voice?.stop();
    _music?.setVolume(_musicVolume);
  }

  void setMusic(bool value) {
    _musicOn = value;
    if (value) {
      _startMusic();
    } else {
      _playing = false;
      _music?.stop();
    }
  }

  Future<void> _startMusic() async {
    if (!_musicOn || _playing) return;
    _playing = true;
    try {
      final player = _music ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource('sounds/music.wav'), volume: _musicVolume);
    } catch (error) {
      _playing = false;
      debugPrint('Music failed: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) hush();
    if (!_playing) return;
    if (state == AppLifecycleState.resumed) {
      _music?.resume();
    } else {
      _music?.pause();
    }
  }
}