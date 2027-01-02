import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/controllers/game_controller.dart';
import '../../game/daily/daily_challenge.dart';
import '../../game/generator/level_generator.dart';
import '../../game/generator/difficulty_director.dart';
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
import 'hud_widgets.dart';
import '../../game/painter/parking_painter.dart';
import 'parking_panel.dart';
import 'police_escort.dart';
import 'police_helper.dart';
import 'premium_card.dart';
import 'tilted_board.dart';
import 'win_popup.dart';
import 'lose_popup.dart';
import 'power_tutorial.dart';

Level _generate((int, bool, int) request) =>
    const LevelGenerator().generate(
      request.$1,
      eased: request.$2,
      adjust: request.$3,
    );

Level _generateDaily(DailyChallenge challenge) =>
    const LevelGenerator().generateDaily(challenge);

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
  late final AnimationController _shake;

  late int _number = widget.startLevel;

  GameController? _game;
  DailyChallenge? _dailyChallenge;

  final List<ExitingBus> _exiting = [];

  int? _shaking;
  bool _bombMode = false;
  bool _alert = false;
  String? _banner;

  Timer? _bannerTimer;
  Timer? _alertTimer;

  Pace _pace = Pace.medium;

  DateTime? _levelStartedAt;

  bool _assisted = false;
  bool _police = false;
  final _parkingKey = GlobalKey();
  bool _ease = false;

  int _alertId = 0;
  final Map<int, int> _fails = {};

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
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
      _alert = false;
    });

    await Future<void>.delayed(
      const Duration(milliseconds: 60),
    );

    old?.dispose();

    if (!mounted) return;

    final eased = _ease;
    _ease = false;

    _assisted = false;
    _police = false;

    final progress = context.read<ProgressService>();

    final challenge = widget.daily
        ? DailyChallenge.forDate()
        : null;

    final level = widget.daily
        ? await compute(_generateDaily, challenge!)
        : await compute(
            _generate,
            (
              _number,
              eased,
              progress.paceAdjust,
            ),
          );

    if (!mounted) return;

    final moveLimit = challenge?.moveLimitFor(
      level.solution.length,
    );

    final game = GameController(
      level.board,
      ring: level.ring,
      slots: level.slots,
      hints: progress.count(PowerUp.hint),
      undos: progress.count(PowerUp.undo),
      bombs: progress.count(PowerUp.bomb),
      shuffles: progress.count(PowerUp.shuffle),
      dailyMode: widget.daily,
      dailyMoveLimit: moveLimit,
      dailyHeartLimit: challenge?.heartLimit,
    );

    _dailyChallenge = challenge;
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

        if (last == GameStatus.won ||
            last == GameStatus.failed) {
          final line = last == GameStatus.won
              ? 'win'
              : 'fail';

          Future.delayed(
            const Duration(milliseconds: 900),
            () {
              if (mounted && game.status == last) {
                AudioService.instance.speak(line);
              }
            },
          );
        }

        if (last == GameStatus.failed) {
          AudioService.instance.play(Sfx.fail);

          _fails[_number] = (_fails[_number] ?? 0) + 1;

          if (!widget.daily) {
            progress.noteFail();
          }
        }
      }

      if (!widget.daily) {
        progress.saveItems({
          PowerUp.hint: game.hints,
          PowerUp.undo: game.undos,
          PowerUp.bomb: game.bombs,
          PowerUp.shuffle: game.shuffles,
        });
      }

      if (game.status != GameStatus.won || rewarded) {
        return;
      }

      rewarded = true;

      if (widget.daily) {
        progress.claimDaily(_dailyChallenge?.dateKey);
      } else {
        progress.record(_number, game.stars);

        final startedAt = _levelStartedAt;

        final durationSeconds = startedAt == null
            ? 0
            : DateTime.now()
                .difference(startedAt)
                .inSeconds;

        progress.recordLevelPerformance(
          LevelPerformance(
            levelNumber: _number,
            durationSeconds: durationSeconds,
            expectedDurationSeconds: _expectedDuration(_number),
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
            recordedAtEpochMs:
                DateTime.now().millisecondsSinceEpoch,
          ),
        );

        progress.noteWin(
          heartsLeft: game.hearts,
          assisted: assisted(),
        );
      }

      final bonus = widget.daily
          ? 0
          : (game.bestCombo > 1
                  ? game.bestCombo * 3
                  : 0) +
              level.pace.bonusCoins;

      if (bonus > 0) {
        progress.addCoins(bonus);
      }
    });

    _bannerTimer?.cancel();

    setState(() {
      _game = game;
      _pace = level.pace;
      _banner = !widget.daily && _number > 5
          ? level.pace.banner
          : null;
    });

    _bannerTimer = Timer(
      const Duration(milliseconds: 3000),
      () {
        if (mounted) {
          setState(() => _banner = null);
        }
      },
    );
  }

  int _expectedDuration(int level) {
    if (level <= 10) return 150;
    if (level <= 25) return 210;
    if (level <= 50) return 270;
    if (level <= 100) return 330;
    return 390;
  }

  @override
  void dispose() {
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

      AudioService.instance.play(
        used ? Sfx.exit : Sfx.error,
      );

      if (used) {
        _launch(arrow);
      } else {
        _bombRefused(game);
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

      if (game.ring.isNotEmpty &&
          !game.parked.contains(null)) {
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
          Vibration.vibrate(
            pattern: [0, 90, 70, 140],
          );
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
        decoration:
            context.watch<ProgressService>().background,
        image: 'bg_game',
        opacity: .9,
        child: SafeArea(
          child: game == null
              ? const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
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
                            bonus: widget.daily
                                ? 0
                                : (game.bestCombo > 1
                                        ? game.bestCombo * 3
                                        : 0) +
                                    _pace.bonusCoins,
                            nextLabel: widget.daily
                                ? 'Done'
                                : 'Next level',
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
            title: widget.daily
                ? 'DAILY CHALLENGE'
                : 'LEVEL $_number',
            busesLeft: board.arrows.length,
            progress: game.progress,
            hearts: game.hearts,
            maxHearts: widget.daily
                ? _dailyChallenge?.heartLimit ??
                    GameController.maxHearts
                : GameController.maxHearts,
            onPause: game.togglePause,
          ),

          if (widget.daily &&
              game.dailyMoveLimit != null)
            Padding(
              padding: const EdgeInsets.only(
                top: 8,
                bottom: 5,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF202943),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: game.remainingMoves <= 3
                        ? AppColors.red
                        : const Color(0xFF526181),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.directions_bus_rounded,
                      color: Color(0xFFFFD477),
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'MOVES LEFT',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      '${game.remainingMoves}',
                      style: TextStyle(
                        color: game.remainingMoves <= 3
                            ? AppColors.red
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 2),

          if (game.ring.isNotEmpty)
            SizedBox(
              key: _parkingKey,
              child: ParkingPanel(
                key: ObjectKey(game),
                game: game,
              ),
            ),

          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    maxScale: 2.5,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(
                        4,
                        2,
                        4,
                        4,
                      ),
                      alignment: Alignment.center,
                      child: TiltedBoard(
                        aspectRatio:
                            board.columns / board.rows,
                        child: LayoutBuilder(
                          builder: (context, box) =>
                              GestureDetector(
                            onTapUp: (details) {
                              final side =
                                  box.maxWidth / board.columns;

                              final col = (details
                                      .localPosition.dx ~/
                                  side)
                                  .clamp(0, board.columns - 1);

                              final row = (details
                                      .localPosition.dy ~/
                                  side)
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

                if (game.status == GameStatus.stuck &&
                    !_bombMode)
                  Positioned.fill(
                    child: _stuckOverlay(game),
                  ),

                if (!widget.daily)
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
                      escort: (from) => escortParking(
                        context,
                        game: game,
                        parking: _parkingKey,
                        from: from,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          if (!widget.daily)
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
    if (await showPowerTutorialOnce(context, power) &&
        mounted) {
      use();
    }
  }

  Widget _stuckOverlay(GameController game) {
    final full = game.ring.isNotEmpty &&
        !game.parked.contains(null);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (_, t, child) =>
          Opacity(opacity: t, child: child),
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
                title: widget.daily
                    ? 'CHALLENGE BLOCKED'
                    : 'NO MOVES LEFT',
                message: widget.daily
                    ? 'This daily puzzle has no available moves. Try again tomorrow.'
                    : 'Use Undo, Bomb or Shuffle below, or start the level again.',
                actions: [
                  if (!widget.daily && full)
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
        if (!widget.daily)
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
    if (_bombMode) return 'Tap a bus to send it away';

    if (game.deadEnd) {
      return widget.daily
          ? 'No solution found. Restart the challenge.'
          : 'Dead end! Use Undo, Bomb or Shuffle';
    }

    if (game.ring.isNotEmpty && _number <= 8) {
      return 'Send buses of the ring colour first. Others wait in parking.';
    }

    if (_number == 1) {
      return 'Tap a bus with a clear road';
    }

    final types = game.board.arrows.values
        .map((a) => a.type)
        .toSet();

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
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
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
                _banner!,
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

    final bus = ExitingBus(arrow, controller);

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

  /// With a full parking the bomb only works on the colour wanted next. Say
  /// so, or the button looks broken.
  void _bombRefused(GameController game) {
    final front = game.frontColor;
    if (front == null || game.parked.contains(null)) return;
    const names = ParkingPainter.colourNames;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Parking is full: bomb a ${names[front % names.length]} vehicle.'),
      ),
    );
  }

  Future<bool> _watchAd() async {
    final earned =
        await AdService.instance.showRewarded();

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
    if (widget.daily) return;
    if (!await _watchAd()) return;

    _ease = true;
    _assisted = true;
    game.revive();
  }

  Future<void> _skip() async {
    if (widget.daily) return;
    if (!await _watchAd()) return;

    _ease = true;
    _assisted = true;

    final progress = context.read<ProgressService>();

    progress.record(_number, 1);
    // No noteWin here: the losses stay counted, so the next level is eased.

    _next(showAd: false);
  }

  Future<void> _slotAd(GameController game) async {
    if (widget.daily) return;
    if (await _watchAd()) game.addSlot();
  }

  Future<void> _powerAd(VoidCallback grant) async {
    if (widget.daily) return;
    if (await _watchAd()) grant();
  }

  Future<void> _hintAd(GameController game) async {
    if (widget.daily) return;
    if (!await _watchAd()) return;

    game.grantHint();
    game.useHint();
  }

  Future<void> _next({bool showAd = true}) async {
    if (widget.daily) {
      Navigator.pop(context);
      return;
    }

    if (showAd) {
      final removed =
          context.read<ProgressService>().adsRemoved;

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

    final canSkip = !widget.daily &&
        (_fails[_number] ?? 0) >=
            (_pace == Pace.extreme ? 2 : 3);

    final colour = paused
        ? AppColors.blue
        : AppColors.red;

    return PopupScrim(
      child: GamePopup(
        key: ValueKey(paused),
        bright: paused,
        width: paused ? 340 : 320,
        title: paused
            ? 'PAUSED'
            : widget.daily
                ? 'CHALLENGE FAILED'
                : 'OUT OF HEARTS',
        accent: colour,
        emblemHeight: paused ? 96 : 140,
        emblem: paused
            ? PopupBadge(icon: Icons.pause_rounded, color: colour)
            : const SadPassenger(),
        onClose: paused ? game.togglePause : null,
        children: [
          if (!paused) ...[
            SoClose(left: game.board.arrows.length),
            const SizedBox(height: 12),
          ],
          if (!paused && !widget.daily) ...[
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
            icon: paused
                ? Icons.play_arrow_rounded
                : Icons.refresh_rounded,
            color: AppColors.green,
            onPressed: paused ? game.togglePause : game.restart,
          ),

          SizedBox(height: paused ? 14 : 8),

          if (paused)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _pauseButton('Home', Icons.home_rounded, AppColors.orange,
                    () => Navigator.pop(context)),
                // The level stays paused while the settings are open.
                _pauseButton('Settings', Icons.settings_rounded,
                    AppColors.purple,
                    () => Navigator.pushNamed(context, AppRoutes.settings)),
              ],
            )
          else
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

  /// A round button with its name below, on the pause card.
  Widget _pauseButton(
          String label, IconData icon, Color color, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: () {
            AudioService.instance.play(Sfx.tap);
            onTap();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 62,
                child: PopupBadge(icon: icon, color: color),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF2B2A66),
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );
}