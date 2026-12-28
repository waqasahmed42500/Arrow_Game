import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../game/controllers/game_controller.dart';
import '../../game/models/lot_state.dart';
import '../../game/painter/parking_painter.dart';

/// Shows the passenger ring and the parking slots. It plays the controller's
/// events one after another, so the picture follows the rules smoothly.
class ParkingPanel extends StatefulWidget {
  const ParkingPanel({super.key, required this.game});

  final GameController game;

  @override
  State<ParkingPanel> createState() => _ParkingPanelState();
}

class _ParkingPanelState extends State<ParkingPanel>
    with SingleTickerProviderStateMixin {
  final Queue<LotEvent> _queue = Queue();
  late final AnimationController _clock = AnimationController(vsync: this);
  late List<int?> _slots = List<int?>.filled(widget.game.slots, null);
  int _consumed = 0;
  LotStep? _step;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGame);
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGame);
    _clock.dispose();
    super.dispose();
  }

  void _onGame() {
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
          _step = null;
        });
        continue;
      }
      final boards = event.type == LotEventType.board;
      final step = LotStep(event, boards ? widget.game.ring[_consumed] : null);
      setState(() {
        if (!boards) _slots[event.slot] = event.color;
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
          min(box.maxWidth * .45, MediaQuery.sizeOf(context).height * .22);
      return SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: ParkingPainter(
            ring: widget.game.ring,
            consumed: _consumed,
            slots: widget.game.slots,
            parked: List.of(_slots),
            step: _step,
            clock: _clock,
          ),
        ),
      );
    });
  }
}