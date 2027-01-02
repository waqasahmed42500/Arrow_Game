import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/controllers/game_controller.dart';
import '../../game/models/lot_state.dart';
import '../../game/painter/parking_painter.dart';
import '../../services/audio/audio_service.dart';

/// Shows the passenger ring and the parking slots. It plays the controller's
/// events one after another, so the picture follows the rules smoothly.
class ParkingPanel extends StatefulWidget {
  const ParkingPanel({super.key, required this.game});

  final GameController game;

  @override
  State<ParkingPanel> createState() => _ParkingPanelState();
}

class _ParkingPanelState extends State<ParkingPanel>
    with TickerProviderStateMixin {
  static const _backgroundAsset = 'assets/images/passenger_bg.png';

  final Queue<LotEvent> _queue = Queue();
  late final AnimationController _clock;
  late final AnimationController _idle;
  final Stopwatch _patience = Stopwatch()..start();
  late List<int?> _slots = List<int?>.filled(widget.game.slots, null);
  int _consumed = 0;
  LotStep? _step;
  bool _running = false;
  Map<int, int> _lengths = {};
  Timer? _talk;
  ui.Image? _background;

  /// 0: quiet so far, 1: asked where the bus is, 2: told us to hurry.
  int _said = 0;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this);
    _idle = AnimationController(
      vsync: this, duration: const Duration(seconds: 2))
    ..repeat();
    widget.game.addListener(_onGame);
    _talk = Timer.periodic(
        const Duration(milliseconds: 500), (_) => _speakUp());
    _loadBackground();
  }

  /// Loads the scenery behind the passengers. The game still works without it.
  Future<void> _loadBackground() async {
    try {
      final data = await rootBundle.load(_backgroundAsset);
      final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _background = frame.image);
    } catch (error) {
      debugPrint('Could not load $_backgroundAsset: $error');
    }
  }

  /// Says the line in the speech bubble, once each time it appears.
  void _speakUp() {
    final waited = _patience.elapsed.inSeconds;
    if (waited < 7) {
      _said = 0;
      return;
    }
    final stage = waited >= 14 ? 2 : 1;
    final ring = widget.game.ring;
    final awake = WidgetsBinding.instance.lifecycleState;
    if (stage <= _said ||
        _step != null ||
        _consumed >= ring.length ||
        widget.game.status != GameStatus.playing ||
        (awake != null && awake != AppLifecycleState.resumed) ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    _said = stage;
    const names = ParkingPainter.colourNames;
    final colour = names[ring[_consumed].color % names.length];
    AudioService.instance.speak('${stage == 2 ? 'hurry' : 'where'}_$colour');
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGame);
    _talk?.cancel();
    AudioService.instance.hush();
    _clock.dispose();
    _idle.dispose();
    _background?.dispose();
    super.dispose();
  }

  void _onGame() {
    // Nobody gets impatient while the game is paused or over.
    if (widget.game.status != GameStatus.playing) {
      _patience
        ..stop()
        ..reset();
    } else {
      _patience.start();
    }
    _queue.addAll(widget.game.takeEvents());
    if (!_running) _run();
  }

  Future<void> _run() async {
    _running = true;
    while (_queue.isNotEmpty) {
      final event = _queue.removeFirst();
      if (event.type == LotEventType.reset) {
        setState(() {
          _consumed = event.consumed;
          _slots = List.of(event.parked);
          _lengths = Map.of(event.lengths);
          _step = null;
        });
        continue;
      }
      final boards = event.type == LotEventType.board;
      if (boards) _patience.reset();
      final step = LotStep(event, boards ? widget.game.ring[_consumed] : null);
      setState(() {
        if (!boards) {
          _slots[event.slot] = event.color;
          _lengths[event.slot] = event.length;
        }
        _step = step;
      });
      // A vehicle leaving its bay is quick, so the officer need not wait.
      // A parked vehicle driving out is kept slow enough to be seen.
      final speed = _queue.isNotEmpty
          ? .5
          : (event.slot >= 0 && boards ? .7 : 1.0);
      _clock.duration = Duration(milliseconds: (step.duration * speed).round());
      try {
        await _clock.forward(from: 0);
      } on TickerCanceled {
        return;
      }
      if (!mounted) return;
      setState(() {
        if (boards) {
          if (event.slot >= 0) _slots[event.slot] = null;
          _consumed++;
        }
        _step = null;
      });
    }
    _running = false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final height =
          min(box.maxWidth * .55, MediaQuery.sizeOf(context).height * .26);
      return SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: ParkingPainter(
            ring: widget.game.ring,
            consumed: _consumed,
            slots: widget.game.slots,
            parked: List.of(_slots),
            lengths: Map.of(_lengths),
            step: _step,
            clock: _clock,
            idle: _idle,
            patience: _patience,
            background: _background,
          ),
        ),
      );
    });
  }
}