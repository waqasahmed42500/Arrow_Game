import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';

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
  final Queue<LotEvent> _queue = Queue();
  late final AnimationController _clock = AnimationController(vsync: this);
  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(seconds: 2))
    ..repeat();
  final Stopwatch _patience = Stopwatch()..start();
  late List<int?> _slots = List<int?>.filled(widget.game.slots, null);
  int _consumed = 0;
  LotStep? _step;
  bool _running = false;
  Map<int, int> _lengths = {};
  Timer? _talk;

  /// 0: quiet so far, 1: asked where the bus is, 2: told us to hurry.
  int _said = 0;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGame);
    _talk = Timer.periodic(
        const Duration(milliseconds: 500), (_) => _speakUp());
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
      final speed = _queue.isNotEmpty ? .5 : 1.0;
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
          min(box.maxWidth * .47, MediaQuery.sizeOf(context).height * .225);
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
          ),
        ),
      );
    });
  }
}