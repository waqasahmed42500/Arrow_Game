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

class _EscortState extends State<_Escort> with TickerProviderStateMixin {
  static const _width = 104.0, _height = 156.0;
  static const _frames = 6;

  /// One full walking cycle.
  late final AnimationController _step;

  /// The rings of sound leaving the whistle.
  late final AnimationController _sound;
  late Offset _feet = widget.from;
  Duration _walk = Duration.zero;
  bool _walking = false, _right = false, _done = false;
  String? _says = 'Leave it to me!';

  bool get _onLeft => _feet.dx < MediaQuery.sizeOf(context).width / 2;

  /// False once the player has left the level.
  bool get _here {
    final at = widget.parking.currentContext;
    return mounted && at != null && (ModalRoute.of(at)?.isCurrent ?? false);
  }

  @override
  void initState() {
    super.initState();
    _step = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420))
      ..repeat();
    _sound = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Loaded up front, so no frame blinks while he walks.
      for (var i = 1; i <= _frames; i++) {
        precacheImage(AssetImage('assets/images/police_walk_$i.png'), context);
      }
      precacheImage(
          const AssetImage('assets/images/police_whistle.png'), context);
      precacheImage(
          const AssetImage('assets/images/police_done.png'), context);
      _run();
    });
  }

  @override
  void dispose() {
    _step.dispose();
    _sound.dispose();
    super.dispose();
  }

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  void _blow() {
    AudioService.instance.play(Sfx.whistle);
    _sound.forward(from: 0).then((_) {
      if (mounted && !_walking) _sound.forward(from: 0);
    });
  }

  Future<void> _go(Offset to) async {
    if (!_here) return;
    final ms = ((to - _feet).distance / .8).clamp(160, 420).round();
    setState(() {
      _walk = Duration(milliseconds: ms);
      _right = to.dx > _feet.dx + 4;
      _walking = true;
      _says = null;
      _feet = to;
    });
    await _wait(ms);
    if (mounted) setState(() => _walking = false);
  }

  Future<void> _run() async {
    try {
      await _visit();
    } finally {
      widget.onDone();
    }
  }

  Future<void> _visit() async {
    // He blows where he stands before setting off.
    _blow();
    await _wait(450);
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
          _right = false;
        });
        HapticFeedback.mediumImpact();
        _blow();
        await _wait(220);
        if (!_here) break;
        game.towSlot(slot);
        // He moves on while the vehicle is still driving away.
        await _wait(330);
      }
      // Let the last vehicle get clear.
      await _wait(450);
      await _go(home);
      if (_here) {
        setState(() {
          _right = false;
          _done = true;
          _says = 'All done!';
        });
        AudioService.instance.speak('all_done');
        await _wait(800);
        await _go(Offset(MediaQuery.sizeOf(context).width + _width, home.dy));
      }
    }
  }

  Widget _picture(String name, {String? orElse}) => Image.asset(
        'assets/images/$name.png',
        height: _height,
        cacheHeight: 480,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => orElse == null
            ? const SizedBox(height: _height)
            : _picture(orElse),
      );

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
                  builder: (_, __) {
                    if (_walking) {
                      final frame = (_step.value * _frames).floor() % _frames;
                      final bob = sin(_step.value * pi * 4).abs() * 3;
                      return Transform.translate(
                        offset: Offset(0, -bob),
                        child: Transform.flip(
                          flipX: _right,
                          child: _picture('police_walk_${frame + 1}'),
                        ),
                      );
                    }
                    // police_done.png is used if it has been added.
                    if (_done) {
                      return _picture('police_done', orElse: 'police_wave');
                    }
                    // On the left half he points right, towards the road.
                    return Transform.flip(
                      flipX: _onLeft,
                      child: _picture('police_whistle'),
                    );
                  },
                ),
                if (!_walking && !_done)
                  Positioned.fill(
                    child: IgnorePointer(
                      // The sound mirrors with him, out of the whistle.
                      child: Transform.flip(
                        flipX: _onLeft,
                        child: CustomPaint(painter: _WhistleSound(_sound)),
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

/// Arcs and small sparks that spread from the mouth of the whistle.
class _WhistleSound extends CustomPainter {
  _WhistleSound(this.time) : super(repaint: time);

  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    if (!time.isAnimating) return;
    // Where the whistle is on police_whistle.png (768 x 1152).
    final wide = size.height * 2 / 3;
    final mouth = Offset((size.width - wide) / 2 + wide * 462 / 768,
        size.height * 350 / 1152);
    Paint stroke(Color colour, double width) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    for (var ring = 0; ring < 3; ring++) {
      final t = (time.value + ring / 3) % 1;
      final area = Rect.fromCircle(center: mouth, radius: 10 + t * 38);
      final fade = 1 - t;
      canvas.drawArc(area, -1.05, 1.5, false,
          stroke(const Color(0xFF1E88E5).withValues(alpha: fade), 6));
      canvas.drawArc(area, -1.05, 1.5, false,
          stroke(Colors.white.withValues(alpha: fade), 3));
    }
    for (final angle in const [-1.25, -.35, .55]) {
      final away = Offset(cos(angle), sin(angle));
      final from = 20 + time.value * 30;
      canvas.drawLine(
          mouth + away * from,
          mouth + away * (from + 9),
          stroke(
              const Color(0xFFFFC928).withValues(alpha: 1 - time.value), 3.5));
    }
  }

  @override
  bool shouldRepaint(_WhistleSound old) => old.time != time;
}
