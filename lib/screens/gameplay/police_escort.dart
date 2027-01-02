import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/controllers/game_controller.dart';
import '../../game/painter/parking_painter.dart';
import '../../services/audio/audio_service.dart';

/// Walks the officer from [from] to each parked vehicle in turn, sends it
/// home, then brings him back to say he is done.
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
        if (entry.mounted) {
          entry.remove();
        }

        if (!done.isCompleted) {
          done.complete();
        }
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

class _EscortState extends State<_Escort>
    with TickerProviderStateMixin {
  // Police character size intentionally unchanged.
  static const _width = 104.0;
  static const _height = 156.0;

  static const _frames = 6;

  // Faster walking animation.
  static const _walkCycleMs = 560;

  late final AnimationController _step;
  late final AnimationController _sound;

  late Offset _feet;

  Duration _walk = Duration.zero;

  bool _walking = false;
  bool _right = false;
  bool _done = false;
  bool _finished = false;

  /// Vehicles he still owes the player.
  final _pending = <int>[];

  String? _says = 'Leave it to me!';

  bool get _onLeft =>
      _feet.dx < MediaQuery.sizeOf(context).width / 2;

  /// Prevents the officer from continuing after leaving this level.
  bool get _here {
    final at = widget.parking.currentContext;

    return mounted &&
        at != null &&
        (ModalRoute.of(at)?.isCurrent ?? false);
  }

  @override
  void initState() {
    super.initState();

    _feet = widget.from;

    _step = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _walkCycleMs),
    )..repeat();

    _sound = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Preload walking frames to avoid image flickering.
      for (var i = 1; i <= _frames; i++) {
        precacheImage(
          AssetImage('assets/images/police_walk_$i.png'),
          context,
        );
      }

      precacheImage(
        const AssetImage('assets/images/police_whistle.png'),
        context,
      );

      precacheImage(
        const AssetImage('assets/images/police_done.png'),
        context,
      );

      precacheImage(
        const AssetImage('assets/images/police_wave.png'),
        context,
      );

      _run();
    });
  }

  @override
  void dispose() {
    _step.dispose();
    _sound.dispose();
    super.dispose();
  }

  Future<void> _wait(int ms) {
    return Future<void>.delayed(
      Duration(milliseconds: ms),
    );
  }

  void _blow() {
    if (!mounted) return;

    AudioService.instance.play(Sfx.whistle);

    _sound.forward(from: 0).then((_) {
      if (mounted && !_walking && !_done) {
        _sound.forward(from: 0);
      }
    });
  }

  /// Moves the officer smoothly to the next position.
  /// Distance-based timing makes nearby cars faster to reach.
  Future<void> _go(Offset to) async {
    if (!_here) return;

    final distance = (to - _feet).distance;

    final ms = (distance / .45)
        .clamp(300.0, 800.0)
        .round();

    setState(() {
      _walk = Duration(milliseconds: ms);
      _right = to.dx > _feet.dx + 4;
      _walking = true;
      _says = null;
      _feet = to;
    });

    await _wait(ms);

    if (mounted) {
      setState(() {
        _walking = false;
      });
    }
  }

  Future<void> _run() async {
    if (_finished) return;

    try {
      await _visit();
    } catch (error, stackTrace) {
      debugPrint('Police escort failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      // The visit was paid for: if it was cut short while the level is
      // still there, send the rest home at once.
      if (widget.parking.currentContext != null) {
        _pending.forEach(widget.game.towSlot);
        _pending.clear();
      }
      if (!_finished) {
        _finished = true;
        widget.onDone();
      }
    }
  }

  Future<void> _visit() async {
    if (!_here) return;

    // Initial whistle.
    _blow();
    AudioService.instance.speak('help_done');
    // Noted first, so that nothing is lost if he is interrupted.
    for (var slot = 0; slot < widget.game.parked.length; slot++) {
      if (widget.game.parked[slot] != null) _pending.add(slot);
    }
    await _wait(700);

    if (!_here) return;

    final parkingContext = widget.parking.currentContext;
    if (parkingContext == null) return;

    final box =
        parkingContext.findRenderObject() as RenderBox?;

    if (box == null || !box.hasSize) return;

    final game = widget.game;

    // Keep the same police positioning relative to each parking slot.
    Offset below(int slot) {
      return box.localToGlobal(
        ParkingPainter.slotSpot(
              box.size,
              game.slots,
              slot,
            ) +
            const Offset(0, _height + 6),
      );
    }

    final home = box.localToGlobal(
      Offset(
        box.size.width / 2,
        box.size.height + _height * .9,
      ),
    );

    // Snapshot occupied slots before starting the escort.
    // This keeps the visit order stable while vehicles are removed.
    final slotsToTow = List<int>.of(_pending);

    for (final slot in slotsToTow) {
      if (!_here) break;

      // Another state change may already have cleared this slot.
      if (slot >= game.parked.length ||
          game.parked[slot] == null) {
        continue;
      }

      await _go(below(slot));

      if (!_here) break;

      if (game.parked[slot] == null) {
        continue;
      }

      setState(() {
        _right = false;
      });

      HapticFeedback.mediumImpact();

      // Police blows the whistle before towing.
      _blow();

      await _wait(160);

      if (!_here) break;

      // Remove the parked vehicle through the existing game logic.
      game.towSlot(slot);
      _pending.remove(slot);

      // Let this vehicle drive off before he walks to the next.
      await _wait(850);
    }

    if (!_here) return;

    // Give the final vehicle a moment to clear the parking area.
    await _wait(280);

    if (!_here) return;

    // Return to the center-bottom position.
    await _go(home);

    if (!_here) return;

    // All Done state.
    setState(() {
      _right = false;
      _walking = false;
      _done = true;
      _says = 'All done!';
    });

    // assets/sounds/voice_all_done.mp3
    await AudioService.instance.speak('all_done');

    // Keep the All Done pose visible while the voice plays.
    await _wait(1100);

    if (!_here) return;

    // Walk off the screen naturally.
    await _go(
      Offset(
        MediaQuery.sizeOf(context).width + _width,
        home.dy,
      ),
    );
  }

  Widget _picture(
    String name, {
    String? orElse,
  }) {
    return Image.asset(
      'assets/images/$name.png',
      height: _height,
      cacheHeight: 480,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) {
        if (orElse == null) {
          return const SizedBox(height: _height);
        }

        return _picture(orElse);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const ModalBarrier(
            dismissible: false,
            color: Colors.transparent,
          ),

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
                // Ground shadow.
                Container(
                  width: 52,
                  height: 8,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(26, 4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),

                // Police animation.
                AnimatedBuilder(
                  animation: _step,
                  builder: (_, __) {
                    if (_walking) {
                      final frame =
                          (_step.value * _frames).floor() %
                              _frames;

                      final bob =
                          sin(_step.value * pi * 4).abs() * 3;

                      return Transform.translate(
                        offset: Offset(0, -bob),
                        child: Transform.flip(
                          flipX: _right,
                          child: _picture(
                            'police_walk_${frame + 1}',
                          ),
                        ),
                      );
                    }

                    if (_done) {
                      return _picture(
                        'police_done',
                        orElse: 'police_wave',
                      );
                    }

                    // Whistle pose.
                    return Transform.flip(
                      flipX: _onLeft,
                      child: _picture('police_whistle'),
                    );
                  },
                ),

                // Whistle sound waves.
                if (!_walking && !_done)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Transform.flip(
                        flipX: _onLeft,
                        child: CustomPaint(
                          painter: _WhistleSound(_sound),
                        ),
                      ),
                    ),
                  ),

                // Speech bubble.
                if (_says != null)
                  Positioned(
                    bottom: _height - 4,
                    left: -30,
                    right: -30,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF1E88E5),
                            width: 2.5,
                          ),
                        ),
                        child: Text(
                          _says!,
                          style: const TextStyle(
                            color: Color(0xFF26305C),
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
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

/// Animated whistle rings and sparks.
class _WhistleSound extends CustomPainter {
  _WhistleSound(this.time) : super(repaint: time);

  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    if (!time.isAnimating) return;

    // Whistle position inside police_whistle.png (768 x 1152).
    final wide = size.height * 2 / 3;

    final mouth = Offset(
      (size.width - wide) / 2 + wide * 462 / 768,
      size.height * 350 / 1152,
    );

    Paint stroke(Color colour, double width) {
      return Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width;
    }

    for (var ring = 0; ring < 3; ring++) {
      final t = (time.value + ring / 3) % 1;

      final area = Rect.fromCircle(
        center: mouth,
        radius: 10 + t * 38,
      );

      final fade = 1 - t;

      canvas.drawArc(
        area,
        -1.05,
        1.5,
        false,
        stroke(
          const Color(0xFF1E88E5).withValues(alpha: fade),
          6,
        ),
      );

      canvas.drawArc(
        area,
        -1.05,
        1.5,
        false,
        stroke(
          Colors.white.withValues(alpha: fade),
          3,
        ),
      );
    }

    for (final angle in const [-1.25, -.35, .55]) {
      final away = Offset(
        cos(angle),
        sin(angle),
      );

      final from = 20 + time.value * 30;

      canvas.drawLine(
        mouth + away * from,
        mouth + away * (from + 9),
        stroke(
          const Color(0xFFFFC928)
              .withValues(alpha: 1 - time.value),
          3.5,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_WhistleSound old) {
    return old.time != time;
  }
}