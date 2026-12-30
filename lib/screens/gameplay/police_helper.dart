import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../game/controllers/game_controller.dart';
import '../../services/audio/audio_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';

/// The traffic officer who slides in when the parking is nearly full.
class PoliceHelper extends StatefulWidget {
  const PoliceHelper({
    super.key,
    required this.game,
    required this.watchAd,
    required this.onShowing,
    required this.onUsed,
  });

  final GameController game;
  final Future<bool> Function() watchAd;
  final ValueChanged<bool> onShowing;
  final VoidCallback onUsed;

  @override
  State<PoliceHelper> createState() => _PoliceHelperState();
}

class _PoliceHelperState extends State<PoliceHelper>
    with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..repeat(reverse: true);
  Timer? _leave;
  bool _shown = false;
  bool _working = false;
  bool _asked = false;

  /// He has already come for the present crowding.
  bool _came = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_check);
  }

  @override
  void dispose() {
    widget.game.removeListener(_check);
    _leave?.cancel();
    _wave.dispose();
    super.dispose();
  }

  void _show(bool value) {
    if (!mounted || _shown == value) return;
    setState(() => _shown = value);
    widget.onShowing(value);
  }

  void _check() {
    // Pausing does not end the visit.
    if (_working || widget.game.status == GameStatus.paused) return;
    if (!widget.game.policeNeeded) {
      _came = false;
      _leave?.cancel();
      _show(false);
      return;
    }
    final stuck = widget.game.status == GameStatus.stuck;
    if (_came && !(stuck && !_shown)) return;
    _came = true;
    _show(true);
    AudioService.instance.speak('help');
    _leave?.cancel();
    // With no moves left he waits; otherwise he does not stay in the way.
    if (!stuck) _leave = Timer(const Duration(seconds: 8), _goAway);
  }

  void _goAway() {
    if (!_asked && !_working) _show(false);
  }

  Future<void> _ask() async {
    if (_asked || _working) return;
    _asked = true;
    final progress = context.read<ProgressService>();
    final free = !progress.policeTried;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // Drawn first, so the card stands in front of him.
            Image.asset('assets/images/police_wave.png',
                height: 170, cacheHeight: 510),
            Container(
              margin: const EdgeInsets.only(top: 118),
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF4A45A8), Color(0xFF241F5C)],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFF2CF7A), width: 4),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black54,
                      blurRadius: 24,
                      offset: Offset(0, 10)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'CLEAR THE PARKING?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(color: Colors.black54, offset: Offset(0, 3))
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    free
                        ? 'The officer sends every parked bus home.\nFirst time is free!'
                        : 'Watch a short ad and the officer sends every parked bus home.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 58,
                    width: double.infinity,
                    child: GlossyButton(
                      label: free ? 'Help me' : 'Watch ad',
                      icon: free
                          ? Icons.pan_tool_rounded
                          : Icons.ondemand_video_rounded,
                      color: AppColors.green,
                      onPressed: () => Navigator.pop(dialog, true),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('No thanks',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final agreed = yes == true && (free || await widget.watchAd());
    _asked = false;
    if (!mounted) return;
    if (!agreed) {
      if (widget.game.status != GameStatus.stuck) _show(false);
      return;
    }
    _leave?.cancel();
    setState(() => _working = true);
    AudioService.instance.speak('help_done');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (widget.game.callPolice()) {
      widget.onUsed();
      if (free) progress.setPoliceTried();
    }
    // Stay while the buses drive away.
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;
    _working = false;
    _show(false);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !_shown,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutBack,
        offset: Offset(_shown ? 0 : 1.2, 0),
        child: Semantics(
          button: true,
          label: 'Traffic police: need any help?',
          child: GestureDetector(
            onTap: _ask,
            child: SizedBox(
              width: 112,
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_working)
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () => _show(false),
                      child: Semantics(
                        button: true,
                        label: 'Close',
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.blue, width: 2.5),
                  ),
                  child: Text(
                    _working ? 'Leave it to me!' : 'Need any help?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xFF26305C), fontWeight: FontWeight.w900),
                  ),
                ),
                AnimatedBuilder(
                  animation: _wave,
                  builder: (_, child) => Transform.rotate(
                    angle: sin((_wave.value - .5) * pi) * .05,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                  child: _officer(),
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The officer with a shadow under his feet and behind him, and a little
  /// of the scene's warm light on him.
  Widget _officer() {
    final image = AssetImage(
        'assets/images/police_${_working ? 'whistle' : 'wave'}.png');
    Widget picture([Color? shade]) => Image(
          image: ResizeImage(image, width: 340),
          width: 112,
          color: shade,
          colorBlendMode: shade == null ? null : BlendMode.srcIn,
          gaplessPlayback: true,
        );
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: 66,
          height: 10,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.elliptical(33, 5)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black45, blurRadius: 9, spreadRadius: 2),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(4, 2),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: picture(Colors.black26),
          ),
        ),
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
              Color(0xFFFFF1DE), BlendMode.modulate),
          child: picture(),
        ),
      ],
    );
  }
}