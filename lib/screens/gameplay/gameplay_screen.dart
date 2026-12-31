import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';

import '../../app/theme.dart';
import '../../game/controllers/game_controller.dart';
import '../../game/generator/difficulty_director.dart';
import '../../game/generator/level_generator.dart';
import '../../game/logic/game_engine.dart';
import '../../game/logic/player_performance.dart';
import '../../game/models/arrow.dart';
import '../../game/painter/board_painter.dart';
import '../../services/ads/ad_service.dart';
import '../../services/audio/audio_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/animations/confetti_burst.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/picture_background.dart';
import '../../widgets/popups/game_popup.dart';
import 'board_zoom_slider.dart';
import 'hud_widgets.dart';
import 'parking_panel.dart';
import 'police_helper.dart';
import 'power_tutorial.dart';
import 'premium_card.dart';
import 'tilted_board.dart';
import 'win_popup.dart';
import '../daily/daily_screen.dart';

Level _generate((int, bool, int) request) => const LevelGenerator()
    .generate(request.$1, eased: request.$2, adjust: request.$3);

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    this.startLevel = 1,
    this.daily = false,
  });

  final int startLevel;
  final bool daily;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with TickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  // Board zoom.
  final TransformationController _boardTransform = TransformationController();

  double _boardZoom = 1.0;

  Size _boardViewportSize = Size.zero;

  void _syncBoardZoom() {
    final zoom = _boardTransform.value.getMaxScaleOnAxis();
    final nextZoom = zoom.clamp(.75, 1.5).toDouble();

    if ((nextZoom - _boardZoom).abs() > 0.005 && mounted) {
      setState(() => _boardZoom = nextZoom);
    }
  }

  // Zoom around the exact centre of the board viewport.
  void _changeBoardZoom(double value) {
    final zoom = value.clamp(.75, 1.5).toDouble();

    final centerX = _boardViewportSize.width / 2;
    final centerY = _boardViewportSize.height / 2;

    _boardTransform.value = Matrix4.identity()
      ..translate(
        centerX * (1 - zoom),
        centerY * (1 - zoom),
      )
      ..scale(zoom);
  }

  // Reset both zoom and drag position.
  void _resetBoardZoom() {
    _boardTransform.value = Matrix4.identity();
  }

  late int _number = widget.daily ? DailyScreen.level : widget.startLevel;

  GameController? _game;

  final List<ExitingBus> _exiting = [];

  int? _shaking;
  bool _bombMode = false;
  bool _alert = false;

  String? _banner;
  Timer? _bannerTimer;

  Pace _pace = Pace.medium;

  /// Time starts when the generated level becomes playable.
  DateTime? _levelStartedAt;

  /// True once a rewarded ad has helped on this level.
  bool _assisted = false;

  bool _police = false;

  Timer? _alertTimer;
  int _alertId = 0;

  final Map<int, int> _fails = {};

  /// The level after a rewarded ad is one tier easier.
  bool _ease = false;

  @override
  void initState() {
    super.initState();

    _boardTransform.addListener(_syncBoardZoom);

    _load();
  }

  Future<void> _load() async {
    final old = _game;

    setState(() {
      _game = null;

      for (final bus in _exiting) {
        bus.controller.dispose();
      }

      _exiting.clear();
      _bombMode = false;
    });

    await Future<void>.delayed(const Duration(milliseconds: 60));

    old?.dispose();

    if (!mounted) return;

    final eased = _ease;
    _ease = false;
    _assisted = false;
    _police = false;

    final adjust =
        widget.daily ? 0 : context.read<ProgressService>().paceAdjust;

    final level = await compute(
      _generate,
      (_number, eased, adjust),
    );

    if (!mounted) return;

    final progress = context.read<ProgressService>();
    final number = _number;

    final game = GameController(
      level.board,
      ring: level.ring,
      slots: level.slots,
      hints: progress.count(PowerUp.hint),
      undos: progress.count(PowerUp.undo),
      bombs: progress.count(PowerUp.bomb),
      shuffles: progress.count(PowerUp.shuffle),
    );

    _levelStartedAt = DateTime.now();

    var last = game.status;
    var rewarded = false;

    bool assisted() => _assisted;

    game.addListener(() {
      if (game.status != last) {
        last = game.status;

        if (last == GameStatus.won) {
          AudioService.instance.play(Sfx.win);
        }

        if (last == GameStatus.won || last == GameStatus.failed) {
          final line = last == GameStatus.won ? 'win' : 'fail';

          // After the jingle, so the two don't talk over each other.
          Future.delayed(const Duration(milliseconds: 900), () {
            if (mounted && game.status == last) {
              AudioService.instance.speak(line);
            }
          });
        }

        if (last == GameStatus.failed) {
          AudioService.instance.play(Sfx.fail);
          _fails[number] = (_fails[number] ?? 0) + 1;
          progress.noteFail();
        }
      }

      progress.saveItems({
        PowerUp.hint: game.hints,
        PowerUp.undo: game.undos,
        PowerUp.bomb: game.bombs,
        PowerUp.shuffle: game.shuffles,
      });

      if (game.status != GameStatus.won || rewarded) return;

      rewarded = true;

      if (widget.daily) {
        progress.claimDaily();
      } else {
        progress.record(number, game.stars);

        // Record one result per normally completed level.
        // The ProgressService itself excludes tutorial levels.
        final startedAt = _levelStartedAt;

        final durationSeconds = startedAt == null
            ? 0
            : DateTime.now().difference(startedAt).inSeconds;

        progress.recordLevelPerformance(
          LevelPerformance(
            levelNumber: number,
            durationSeconds: durationSeconds,
            expectedDurationSeconds: _expectedDuration(number),
            failedAttempts: game.failedAttempts,
            restarts: game.restartCount,
            blockedMoves: game.blockedMoves,
            parkingFullEvents: game.parkingFullEvents,
            hintsUsed: game.hintsUsed,
            undosUsed: game.undosUsed,
            bombsUsed: game.bombsUsed,
            shufflesUsed: game.shufflesUsed,
            trafficOfficerUsed: game.officerUsed,
            heartsRemaining: game.hearts,
            completed: true,
            assisted: assisted(),
            recordedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }

      progress.noteWin(
        heartsLeft: game.hearts,
        assisted: assisted(),
      );

      final bonus =
          (game.bestCombo > 1 ? game.bestCombo * 3 : 0) + level.pace.bonusCoins;

      if (bonus > 0) {
        progress.addCoins(bonus);
      }
    });

    _bannerTimer?.cancel();

    setState(() {
      _game = game;
      _pace = level.pace;
      _banner = _number > 5 ? level.pace.banner : null;
    });

    _bannerTimer = Timer(const Duration(milliseconds: 3000), () {
      if (mounted) {
        setState(() => _banner = null);
      }
    });
  }

  /// Approximate expected completion time, scaled gradually by level.
  /// This is used as one signal, not as the only skill measurement.
  int _expectedDuration(int level) {
    if (level <= 10) return 150;
    if (level <= 25) return 210;
    if (level <= 50) return 270;
    if (level <= 100) return 330;
    return 390;
  }

  @override
  void dispose() {
    _boardTransform.removeListener(_syncBoardZoom);
    _boardTransform.dispose();

    for (final bus in _exiting) {
      bus.controller.dispose();
    }

    _shake.dispose();

    _alertTimer?.cancel();
    _bannerTimer?.cancel();

    _game?.dispose();

    super.dispose();
  }

  void _tap(GameController game, int cell) {
    final arrow = game.board.occupant(cell);

    if (arrow == null) return;

    if (_bombMode) {
      setState(() => _bombMode = false);

      final used = game.useBomb(cell);

      AudioService.instance.play(used ? Sfx.exit : Sfx.error);

      if (used) {
        _launch(arrow);
      }

      return;
    }

    final outcome = game.tap(cell);

    if (outcome == MoveOutcome.cracked) {
      AudioService.instance.play(Sfx.tap);
    }

    if (outcome == MoveOutcome.exited) {
      AudioService.instance.play(
        Sfx.exit,
        rate: 1 + min(game.combo, 6) * .06,
      );

      if (context.read<ProgressService>().haptics) {
        HapticFeedback.lightImpact();
      }

      _launch(arrow);

      if (game.ring.isNotEmpty && !game.parked.contains(null)) {
        _showAlert();
      }
    } else if (outcome == MoveOutcome.blocked ||
        outcome == MoveOutcome.locked ||
        outcome == MoveOutcome.parkingFull) {
      if (outcome == MoveOutcome.parkingFull) {
        _showAlert();
      }

      AudioService.instance.play(Sfx.error);

      if (context.read<ProgressService>().haptics) {
        if (outcome == MoveOutcome.locked) {
          Vibration.vibrate(pattern: [0, 90, 70, 140]);
        } else {
          HapticFeedback.heavyImpact();
        }
      }

      setState(() => _shaking = arrow.cell);

      _shake.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;

    return Scaffold(
      body: PictureBackground(
        decoration: context.watch<ProgressService>().background,
        image: 'bg_game',
        opacity: .9,
        child: SafeArea(
          child: game == null
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : ListenableBuilder(
                  listenable: game,
                  builder: (context, _) => Stack(
                    children: [
                      _play(context, game),
                      if (_banner != null) _bannerView(),
                      if (game.status == GameStatus.paused ||
                          game.status == GameStatus.failed)
                        _overlay(context, game),
                      if (game.status == GameStatus.won)
                        Positioned.fill(
                          child: WinPopup(
                            stars: game.stars,
                            combo: game.bestCombo,
                            bonus:
                                (game.bestCombo > 1 ? game.bestCombo * 3 : 0) +
                                    _pace.bonusCoins,
                            nextLabel: widget.daily ? 'Done' : 'Next level',
                            onNext: widget.daily
                                ? () => Navigator.pop(context)
                                : _next,
                            onExit: () => Navigator.pop(context),
                          ),
                        ),
                      if (game.status == GameStatus.won)
                        const Positioned.fill(
                          child: ConfettiBurst(),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _play(BuildContext context, GameController game) {
    final board = game.board;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        children: [
          HudBar(
            title: widget.daily ? 'DAILY CHALLENGE' : 'LEVEL $_number',
            busesLeft: board.arrows.length,
            progress: game.progress,
            hearts: game.hearts,
            maxHearts: GameController.maxHearts,
            onPause: game.togglePause,
          ),
          const SizedBox(height: 8),
          if (game.ring.isNotEmpty)
            ParkingPanel(
              key: ObjectKey(game),
              game: game,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, viewport) {
                _boardViewportSize = Size(
                  viewport.maxWidth,
                  viewport.maxHeight,
                );

                return Stack(
                  children: [
                    Positioned.fill(
                      child: InteractiveViewer(
                        transformationController: _boardTransform,
                        minScale: .75,
                        maxScale: 1.5,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                          alignment: Alignment.center,
                          child: TiltedBoard(
                            aspectRatio: board.columns / board.rows,
                            child: LayoutBuilder(
                              builder: (context, box) => GestureDetector(
                                onTapUp: (details) {
                                  final side = box.maxWidth / board.columns;

                                  final col = (details.localPosition.dx ~/ side)
                                      .clamp(0, board.columns - 1);

                                  final row = (details.localPosition.dy ~/ side)
                                      .clamp(0, board.rows - 1);

                                  _tap(
                                    game,
                                    row * board.columns + col,
                                  );
                                },
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: BoardPainter(
                                    board: board,
                                    shake: _shake,
                                    exiting: List.of(_exiting),
                                    shakingCell: _shaking,
                                    hintCell: game.hintCell,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (_alert &&
                        !_police &&
                        game.status == GameStatus.playing &&
                        game.ring.isNotEmpty &&
                        !game.parked.contains(null))
                      Positioned(
                        key: const ValueKey('alert'),
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 360,
                            child: _lotAlert(game),
                          ),
                        ),
                      )
                    else
                      Positioned(
                        key: ValueKey(
                          'tip $_number ${_message(game)}',
                        ),
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _FadingTip(
                          text: _message(game),
                          stay: _bombMode || game.deadEnd,
                        ),
                      ),

                    if (game.status == GameStatus.stuck && !_bombMode)
                      Positioned.fill(
                        child: _stuckOverlay(game),
                      ),

                    // Vertical board zoom control.
                    Positioned(
                      right: 4,
                      bottom: 62,
                      child: BoardZoomSlider(
                        value: _boardZoom,
                        onChanged: _changeBoardZoom,
                        onReset: _resetBoardZoom,
                      ),
                    ),

                    Positioned(
                      key: ObjectKey(game),
                      right: 0,
                      bottom: 4,
                      child: PoliceHelper(
                        game: game,
                        watchAd: _watchAd,
                        onShowing: (value) {
                          setState(() => _police = value);
                        },
                        onUsed: () => _assisted = true,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          PowerBar(
            buttons: [
              PowerButton(
                icon: Icons.lightbulb,
                label: 'Hint',
                count: game.hints,
                color: AppColors.orange,
                adWhenEmpty: true,
                onTap: game.hints > 0
                    ? () => _withTutorial(
                          PowerUp.hint,
                          game.useHint,
                        )
                    : () => _hintAd(game),
              ),
              PowerButton(
                icon: Icons.undo,
                label: 'Undo',
                count: game.undos,
                color: AppColors.blue,
                adWhenEmpty: true,
                onTap: game.undos > 0
                    ? () => _withTutorial(
                          PowerUp.undo,
                          game.undo,
                        )
                    : () => _powerAd(game.grantUndo),
              ),
              PowerButton(
                icon: Icons.brightness_7,
                label: 'Bomb',
                count: game.bombs,
                color: AppColors.red,
                active: _bombMode,
                adWhenEmpty: true,
                onTap: game.bombs > 0
                    ? () => _withTutorial(
                          PowerUp.bomb,
                          () => setState(
                            () => _bombMode = !_bombMode,
                          ),
                        )
                    : () => _powerAd(game.grantBomb),
              ),
              PowerButton(
                icon: Icons.shuffle,
                label: 'Shuffle',
                count: game.shuffles,
                color: AppColors.purple,
                adWhenEmpty: true,
                onTap: game.shuffles > 0
                    ? () => _withTutorial(
                          PowerUp.shuffle,
                          game.shuffle,
                        )
                    : () => _powerAd(game.grantShuffle),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _withTutorial(
    PowerUp power,
    VoidCallback use,
  ) async {
    if (await showPowerTutorialOnce(context, power) && mounted) {
      use();
    }
  }

  Widget _stuckOverlay(GameController game) {
    final full = game.ring.isNotEmpty && !game.parked.contains(null);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: child,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 5,
            sigmaY: 5,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: Colors.grey.withValues(alpha: .22),
            ),
            child: Center(
              child: PremiumCard(
                icon: Icons.block,
                accent: AppColors.red,
                title: 'NO MOVES LEFT',
                message:
                    'Use Undo, Bomb or Shuffle below, or start the level again.',
                actions: [
                  if (full)
                    PillButton(
                      large: true,
                      label: '+1 slot',
                      icon: Icons.ondemand_video,
                      color: AppColors.orange,
                      onTap: () => _slotAd(game),
                    ),
                  PillButton(
                    large: true,
                    label: 'Restart',
                    icon: Icons.refresh,
                    color: AppColors.blue,
                    onTap: game.restart,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lotAlert(GameController game) {
    return PremiumCard(
      key: ValueKey(_alertId),
      compact: true,
      icon: Icons.local_parking,
      accent: AppColors.red,
      title: 'PARKING FULL',
      message: 'Only the ring colour can leave.',
      actions: [
        PillButton(
          label: '+1 slot',
          icon: Icons.ondemand_video,
          color: AppColors.orange,
          onTap: () => _slotAd(game),
        ),
      ],
      onClose: () => setState(() => _alert = false),
    );
  }

  String _message(GameController game) {
    if (_bombMode) {
      return 'Tap a bus to send it away';
    }

    if (game.deadEnd) {
      return 'Dead end! Use Undo, Bomb or Shuffle';
    }

    if (game.ring.isNotEmpty && _number <= 8) {
      return 'Send buses of the ring colour first. Others wait in parking.';
    }

    if (_number == 1) {
      return 'Tap a bus with a clear road';
    }

    final types = game.board.arrows.values.map((a) => a.type).toSet();

    if (types.contains(ArrowType.bomb)) {
      return 'Bombs turn their neighbours';
    }

    if (types.contains(ArrowType.switcher)) {
      return 'Switch buses turn after every exit';
    }

    if (game.board.arrows.values.any((a) => a.iced)) {
      return 'Tap ice once to break it';
    }

    if (types.contains(ArrowType.chain)) {
      return 'Clear the key bus first';
    }

    return '';
  }

  Widget _bannerView() {
    final colour = switch (_pace) {
      Pace.relief => AppColors.green,
      Pace.hard => AppColors.orange,
      Pace.boss => AppColors.purple,
      _ => AppColors.red,
    };

    return Positioned(
      top: 70,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(_banner),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (_, scale, child) {
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: colour,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white,
                  width: 3,
                ),
              ),
              child: Text(
                _pace == Pace.extreme
                    ? '$_banner  ·  skip with an ad after 2 tries'
                    : _banner!,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAlert() {
    _alertTimer?.cancel();

    if (_game?.status == GameStatus.playing && !_police) {
      AudioService.instance.speak('parking_full');
    }

    setState(() {
      _alert = true;
      _alertId++;
    });

    _alertTimer = Timer(
      const Duration(seconds: 5),
      () {
        if (mounted) {
          setState(() => _alert = false);
        }
      },
    );
  }

  void _launch(Arrow arrow) {
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    final bus = ExitingBus(
      arrow,
      controller,
    );

    controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;

      if (mounted) {
        setState(() => _exiting.remove(bus));
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    });

    setState(() => _exiting.add(bus));

    controller.forward();
  }

  Future<bool> _watchAd() async {
    final earned = await AdService.instance.showRewarded();

    if (!earned && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad not available right now.'),
        ),
      );
    }

    return earned && mounted;
  }

  Future<void> _revive(GameController game) async {
    if (!await _watchAd()) return;

    _ease = true;
    _assisted = true;

    game.revive();
  }

  Future<void> _skip() async {
    if (!await _watchAd()) return;

    _ease = true;
    _assisted = true;

    final progress = context.read<ProgressService>();

    progress.record(_number, 1);

    progress.noteWin(
      heartsLeft: 1,
      assisted: true,
    );

    _next(showAd: false);
  }

  Future<void> _slotAd(GameController game) async {
    if (await _watchAd()) {
      game.addSlot();
    }
  }

  Future<void> _powerAd(VoidCallback grant) async {
    if (await _watchAd()) {
      grant();
    }
  }

  Future<void> _hintAd(GameController game) async {
    if (!await _watchAd()) return;

    game.grantHint();
    game.useHint();
  }

  Future<void> _next({bool showAd = true}) async {
    if (showAd) {
      final removed = context.read<ProgressService>().adsRemoved;

      await AdService.instance.maybeShowInterstitial(
        _number,
        adsRemoved: removed,
      );
    }

    if (!mounted) return;

    _number++;

    _load();
  }

  Widget _overlay(
    BuildContext context,
    GameController game,
  ) {
    final paused = game.status == GameStatus.paused;

    final canSkip = (_fails[_number] ?? 0) >= (_pace == Pace.extreme ? 2 : 3);

    final colour = paused ? AppColors.blue : AppColors.red;

    return PopupScrim(
      child: GamePopup(
        key: ValueKey(paused),
        title: paused ? 'PAUSED' : 'OUT OF HEARTS',
        accent: colour,
        emblem: PopupBadge(
          icon: paused ? Icons.pause_rounded : Icons.heart_broken_rounded,
          color: colour,
        ),
        onClose: paused ? game.togglePause : null,
        children: [
          if (!paused) ...[
            GlossyButton(
              label: 'Watch ad: +1 heart',
              icon: Icons.ondemand_video,
              color: AppColors.orange,
              onPressed: () => _revive(game),
            ),
            const SizedBox(height: 14),
            if (canSkip) ...[
              GlossyButton(
                label: 'Watch ad: skip level',
                icon: Icons.skip_next,
                color: AppColors.purple,
                onPressed: _skip,
              ),
              const SizedBox(height: 14),
            ],
          ],
          GlossyButton(
            label: paused ? 'Resume' : 'Try again',
            icon: paused ? Icons.play_arrow_rounded : Icons.refresh_rounded,
            color: AppColors.green,
            onPressed: paused ? game.togglePause : game.restart,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.home_rounded,
              color: Colors.white70,
            ),
            label: const Text(
              'Home',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class _FadingTip extends StatefulWidget {
  const _FadingTip({
    required this.text,
    required this.stay,
  });

  final String text;
  final bool stay;

  @override
  State<_FadingTip> createState() => _FadingTipState();
}

class _FadingTipState extends State<_FadingTip> {
  bool _visible = true;

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer(
      const Duration(seconds: 4),
      () {
        if (mounted) {
          setState(() => _visible = false);
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _visible || widget.stay ? 1 : 0,
        duration: const Duration(milliseconds: 400),
        child: Center(
          child: HintLine(text: widget.text),
        ),
      ),
    );
  }
}
