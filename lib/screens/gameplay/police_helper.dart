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
import '../../widgets/popups/game_popup.dart';

/// The traffic officer who slides in when the parking is nearly full.
class PoliceHelper extends StatefulWidget {
  const PoliceHelper({
    super.key,
    required this.game,
    required this.watchAd,
    required this.onShowing,
    required this.onUsed,
    required this.escort,
  });

  final GameController game;
  final Future<bool> Function() watchAd;
  final ValueChanged<bool> onShowing;
  final VoidCallback onUsed;

  /// Walks him round the parking, starting from the given point.
  final Future<void> Function(Offset from) escort;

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
        insetPadding: const EdgeInsets.all(12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: GamePopup(
            title: 'CLEAR THE PARKING?',
            accent: AppColors.blue,
            emblemHeight: 140,
            emblem: Image.asset('assets/images/police_wave.png',
                cacheHeight: 510),
            onClose: () => Navigator.pop(dialog, false),
            children: [
              PopupText(free
                  ? 'The officer sends every parked bus home.\nFirst time is free!'
                  : 'Watch a short ad and the officer sends every parked bus home.'),
              const SizedBox(height: 16),
              GlossyButton(
                label: free ? 'Help me' : 'Watch ad',
                icon: free
                    ? Icons.pan_tool_rounded
                    : Icons.ondemand_video_rounded,
                color: AppColors.green,
                onPressed: () => Navigator.pop(dialog, true),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('No thanks',
                    style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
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
    // "All done" is spoken by the escort, after the last bus has left.
    // He sets off from where he stands.
    final box = context.findRenderObject()! as RenderBox;
    final from =
        box.localToGlobal(Offset(box.size.width / 2, box.size.height - 4));
    if (widget.game.startPolice()) {
      widget.onUsed();
      if (free) progress.setPoliceTried();
      await widget.escort(from);
    }
    if (!mounted) return;
    _working = false;
    _show(false);
  }

  @override
  Widget build(BuildContext context) {
    // Out of sight while the walking officer has taken his place.
    return Opacity(
      opacity: _working ? 0 : 1,
      child: IgnorePointer(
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.blue, width: 2.5),
                      ),
                      child: Text(
                        _working ? 'Leave it to me!' : 'Need any help?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFF26305C),
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedBuilder(
                          animation: _wave,
                          builder: (_, child) => Transform.rotate(
                            angle: sin((_wave.value - .5) * pi) * .05,
                            alignment: Alignment.bottomCenter,
                            child: child,
                          ),
                          child: _officer(),
                        ),
                        // Until he has been used once, a hand shows where to tap.
                        if (!_working &&
                            !context.watch<ProgressService>().policeTried)
                          Positioned(
                            left: 34,
                            bottom: 22,
                            child: IgnorePointer(child: _tapHand()),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A hand with one raised finger, tapping again and again.
  Widget _tapHand() => AnimatedBuilder(
        animation: _wave,
        builder: (_, __) {
          final press = Curves.easeInOut.transform(_wave.value);
          return SizedBox(
            width: 60,
            height: 66,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // A ring spreads from the fingertip as it touches.
                Positioned(
                  left: 25 - 8 - press * 14,
                  top: 8 - 8 - press * 14,
                  child: Container(
                    width: 16 + press * 28,
                    height: 16 + press * 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: press),
                          width: 3),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 12 * (1 - press),
                  child: Transform.scale(
                    scale: 1 - press * .1,
                    child: const Icon(
                      Icons.touch_app_rounded,
                      size: 60,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Colors.black87, blurRadius: 6),
                        Shadow(color: Colors.black54, offset: Offset(2, 3)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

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