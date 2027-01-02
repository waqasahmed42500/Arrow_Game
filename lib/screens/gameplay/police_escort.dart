import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/controllers/game_controller.dart';
import '../../game/painter/parking_painter.dart';
import '../../services/audio/audio_service.dart';

/// Walks the officer from [from] to each parked vehicle in turn, sends it
/// home, then brings him back to say he is done. The screen ignores touches
/// until he has left.
Future<void> escortParking(
  BuildContext context, {
  required GameController game,
  required GlobalKey parking,
  required Offset from,
}) {
  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Escort(
      game: game,
      parking: parking,
      from: from,
      onDone: () {
        entry.remove();
        done.complete();
      },
    ),
  );
  Overlay.of(context).insert(entry);
  return done.future;
}

class _Escort extends StatefulWidget {
  const _Escort({
    required this.game,
    required this.parking,
    required this.from,
    required this.onDone,
  });

  final GameController game;
  final GlobalKey parking;
  final Offset from;
  final VoidCallback onDone;

  @override
  State<_Escort> createState() => _EscortState();
}

class _EscortState extends State<_Escort> with SingleTickerProviderStateMixin {
  static const _width = 88.0, _height = 132.0;

  late final _step = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360))
    ..repeat();
  late Offset _feet = widget.from;
  Duration _walk = Duration.zero;
  bool _walking = false, _right = false, _whistle = true;
  String? _says = 'Leave it to me!';

  /// False once the player has left the level.
  bool get _here {
    final at = widget.parking.currentContext;
    return mounted && at != null && (ModalRoute.of(at)?.isCurrent ?? false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    _step.dispose();
    super.dispose();
  }

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> _go(Offset to) async {
    if (!_here) return;
    final ms = ((to - _feet).distance / .32).clamp(250, 900).round();
    setState(() {
      _walk = Duration(milliseconds: ms);
      _right = to.dx > _feet.dx + 4;
      _walking = true;
      _whistle = false;
      _says = null;
      _feet = to;
    });
    await _wait(ms);
    if (mounted) setState(() => _walking = false);
  }

  Future<void> _run() async {
    await _wait(700);
    if (_here) {
      final box =
          widget.parking.currentContext!.findRenderObject()! as RenderBox;
      final game = widget.game;
      // He stands just below a space, so the vehicle stays in view.
      Offset below(int slot) => box.localToGlobal(
          ParkingPainter.slotSpot(box.size, game.slots, slot) +
              const Offset(0, _height + 6));
      final home = box.localToGlobal(
          Offset(box.size.width / 2, box.size.height + _height * .9));
      for (var slot = 0; slot < game.parked.length; slot++) {
        if (game.parked[slot] == null) continue;
        await _go(below(slot));
        if (!_here) break;
        setState(() {
          _whistle = true;
          _right = false;
          _says = 'Off you go!';
        });
        HapticFeedback.mediumImpact();
        await _wait(450);
        if (!_here) break;
        game.towSlot(slot);
        // Time for the passengers to board and the vehicle to drive away.
        await _wait(1300);
      }
      await _go(home);
      if (_here) {
        setState(() {
          _right = false;
          _says = 'All done!';
        });
        AudioService.instance.speak('all_done');
        await _wait(1500);
        await _go(Offset(MediaQuery.sizeOf(context).width + _width, home.dy));
      }
    }
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const ModalBarrier(dismissible: false, color: Colors.transparent),
          AnimatedPositioned(
            duration: _walk,
            curve: Curves.easeInOut,
            left: _feet.dx - _width / 2,
            top: _feet.dy - _height,
            width: _width,
            height: _height,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Shadow on the ground.
                Container(
                  width: 52,
                  height: 8,
                  decoration: const BoxDecoration(
                    borderRadius:
                        BorderRadius.all(Radius.elliptical(26, 4)),
                    boxShadow: [
                      BoxShadow(color: Colors.black45, blurRadius: 8),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: _step,
                  builder: (_, child) {
                    final s = _walking ? sin(_step.value * pi * 2) : 0.0;
                    return Transform.translate(
                      offset: Offset(0, -s.abs() * 7),
                      child: Transform.rotate(
                        angle: s * .07,
                        alignment: Alignment.bottomCenter,
                        child: child,
                      ),
                    );
                  },
                  child: Transform.flip(
                    flipX: _right,
                    child: Image.asset(
                      'assets/images/police_${_whistle ? 'whistle' : 'wave'}.png',
                      height: _height,
                      cacheHeight: 400,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
                if (_says != null)
                  Positioned(
                    bottom: _height - 4,
                    left: -30,
                    right: -30,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFF1E88E5), width: 2.5),
                        ),
                        child: Text(
                          _says!,
                          style: const TextStyle(
                              color: Color(0xFF26305C),
                              fontSize: 13,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}