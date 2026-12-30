import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/audio/audio_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/picture_background.dart';

/// Change these lines when the game gets its final name or slogan.
const _titleTop = 'ARROW';
const _titleBottom = 'REALMS';
const _tagline = 'Your next move changes everything.';

/// Play continues from the player's current level. Set this to false to open
/// the world map instead.
const _playContinuesLevel = true;

const _frame = Color(0xFFF2CF7A);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  /// One slow clock drives every idle animation on the screen.
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  void _go(String route, {Object? arguments}) {
    if (context.read<ProgressService>().haptics) {
      HapticFeedback.selectionClick();
    }
    AudioService.instance.play(Sfx.tap);
    Navigator.pushNamed(context, route, arguments: arguments);
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    return Scaffold(
      body: PictureBackground(
        decoration: progress.background,
        image: 'bg_home',
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Darkens the top and bottom so the text and cards stay readable.
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, .3, .62, 1],
                    colors: [
                      Color(0x66000000),
                      Color(0x00000000),
                      Color(0x22000000),
                      Color(0xAA120A34),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxHeight < 700;
                  final logo =
                      (box.maxHeight * .17).clamp(96.0, 150.0).toDouble();
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minHeight: math.max(0.0, box.maxHeight - 28)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          _topBar(progress),
                          const SizedBox(height: 12),
                          _Enter(delay: 0, child: _hero((box.maxHeight * .34).clamp(200.0, 320.0).toDouble(),
                              logo, compact)),
                          const SizedBox(height: 18),
                          _Enter(delay: 150, child: _playRow(progress)),
                          const SizedBox(height: 22),
                          _Enter(delay: 300, child: _menu(progress, compact)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- top bar -------------------------------------------------------------

  Widget _topBar(ProgressService progress) => Row(
        children: [
          _CoinPill(
            coins: progress.coins,
            onTap: () => _go(AppRoutes.shop),
          ),
          const Spacer(),
          _RoundButton(
            icon: Icons.settings_rounded,
            tooltip: 'Settings',
            onTap: () => _go(AppRoutes.settings),
          ),
        ],
      );

  // ---- logo, title, slogan -------------------------------------------------

  Widget _hero(double height, double logo, bool compact) => Column(
        children: [
          AnimatedBuilder(
            animation: _idle,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, math.sin(_idle.value * math.pi * 2) * 6),
              child: child,
            ),
            child: Image.asset(
              'assets/images/home_hero.png',
              height: height,
              fit: BoxFit.contain,
              semanticLabel: '$_titleTop $_titleBottom',
              errorBuilder: (_, __, ___) => _fallbackHero(logo, compact),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CustomPaint(
              painter: _RibbonPainter(),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 30, vertical: 7),
                child: Text(
                  _tagline,
                  style: TextStyle(
                    color: Color(0xFF5B3A1A),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  Widget _fallbackHero(double logo, bool compact) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Column(
      children: [
        AnimatedBuilder(
          animation: _idle,
          builder: (context, child) {
            final t = _idle.value * math.pi * 2;
            return Transform.translate(
              offset: Offset(0, math.sin(t) * 7),
              child: Transform.rotate(angle: math.sin(t) * .02, child: child),
            );
          },
          child: SizedBox(
            width: logo * 1.5,
            height: logo * 1.25,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // A soft golden glow behind the logo.
                Container(
                  width: logo * 1.35,
                  height: logo * 1.35,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.gold.withValues(alpha: .5),
                        AppColors.gold.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                Image.asset(
                  'assets/images/logo.png',
                  width: logo,
                  height: logo,
                  cacheWidth: (logo * dpr).round(),
                  semanticLabel: 'Game logo',
                  errorBuilder: (_, __, ___) => _fallbackLogo(logo),
                ),
                _Twinkle(clock: _idle, phase: 0, size: 20, x: -.78, y: -.62),
                _Twinkle(clock: _idle, phase: .33, size: 15, x: .82, y: -.35),
                _Twinkle(clock: _idle, phase: .66, size: 12, x: .62, y: .72),
              ],
            ),
          ),
        ),
        SizedBox(height: compact ? 2 : 6),
        _StrokedText(
          _titleTop,
          size: compact ? 42 : 52,
          spacing: 4,
          colors: const [Color(0xFFFFF3A6), AppColors.gold, Color(0xFFE8920F)],
        ),
        Transform.translate(
          offset: const Offset(0, -8),
          child: _StrokedText(
            _titleBottom,
            size: compact ? 24 : 30,
            spacing: 9,
            colors: const [Colors.white, Color(0xFFBFE4FF)],
          ),
        ),
      ],
    );
  }

  /// Shown only if the logo picture is missing.
  Widget _fallbackLogo(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE98A), AppColors.gold, Color(0xFFE99A16)],
          ),
          border: Border.all(color: Colors.white, width: 5),
        ),
        child: Icon(Icons.arrow_upward_rounded,
            color: const Color(0xFF293875), size: size * .63),
      );

  // ---- play button ---------------------------------------------------------

  Widget _playRow(ProgressService progress) {
    final level = progress.unlocked;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _PlayButton(
            level: level,
            clock: _idle,
            onTap: () => _playContinuesLevel
                ? _go(AppRoutes.gameplay, arguments: level)
                : _go(AppRoutes.worlds),
          ),
        ),
        const SizedBox(width: 12),
        _RoundButton(
          icon: Icons.map_rounded,
          tooltip: 'Worlds',
          size: 96,
          asset: 'home_map',
          color: AppColors.blue,
          onTap: () => _go(AppRoutes.worlds),
        ),
      ],
    );
  }

  // ---- the four tiles ------------------------------------------------------

  Widget _menu(ProgressService progress, bool compact) {
    final rewardCount =
        (progress.giftReady ? 1 : 0) + (progress.milestoneReady ? 1 : 0);

    Widget tile(String title, String asset, IconData icon, Color color,
        String route, double phase,
        {int badge = 0}) {
      return Expanded(
        child: _MenuTile(
          title: title,
          asset: asset,
          fallback: icon,
          color: color,
          badge: badge,
          clock: _idle,
          phase: phase,
          compact: compact,
          onTap: () => _go(route),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            tile('Daily challenge', 'home_daily', Icons.calendar_month_rounded,
                AppColors.purple, AppRoutes.daily, 0,
                badge: progress.dailyDone ? 0 : 1),
            const SizedBox(width: 14),
            tile('Rewards', 'home_rewards', Icons.card_giftcard_rounded,
                const Color(0xFFE5484D), AppRoutes.rewards, .25,
                badge: rewardCount),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            tile('Themes', 'home_themes', Icons.palette_rounded,
                AppColors.blue, AppRoutes.themes, .5),
            const SizedBox(width: 14),
            tile('Shop', 'home_shop', Icons.shopping_bag_rounded,
                AppColors.orange, AppRoutes.shop, .75),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pieces
// ---------------------------------------------------------------------------

/// Coin balance in a glass pill. Tapping it opens the shop.
class _CoinPill extends StatelessWidget {
  const _CoinPill({required this.coins, required this.onTap});

  final int coins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '$coins coins. Open the shop',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .38),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _frame, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: AppColors.gold, size: 24),
                const SizedBox(width: 6),
                Text(
                  '$coins',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                      color: AppColors.green, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A round glass button for the corners of the screen.
class _RoundButton extends StatefulWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 46,
    this.color,
    this.asset,
  });

  final String? asset;

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final Color? color;

  @override
  State<_RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<_RoundButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.color;
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: AnimatedScale(
            scale: _down ? .92 : 1,
            duration: const Duration(milliseconds: 90),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: base == null
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: .38),
                      border: Border.all(color: _frame, width: 2),
                    )
                  : BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color.lerp(base, Colors.white, .3)!, base],
                      ),
                      border: Border.all(color: _frame, width: 3.5),
                      boxShadow: [
                        BoxShadow(
                            color: Color.lerp(base, Colors.black, .45)!,
                            offset: const Offset(0, 5)),
                      ],
                    ),
              child: widget.asset == null
                  ? Icon(widget.icon,
                      color: Colors.white, size: widget.size * .52)
                  : Padding(
                      padding: EdgeInsets.zero,
                      // Scaled past the empty edges of the picture.
                      child: Transform.scale(
                        scale: 1.2,
                        child: Image.asset(
                        'assets/images/${widget.asset}.png',
                        errorBuilder: (_, __, ___) => Icon(widget.icon,
                            color: Colors.white, size: widget.size * .52),
                      ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The big green button. It breathes, and a light sweeps across it.
class _PlayButton extends StatefulWidget {
  const _PlayButton({
    required this.level,
    required this.clock,
    required this.onTap,
  });

  final int level;
  final Animation<double> clock;
  final VoidCallback onTap;

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const green = AppColors.green;
    final dark = Color.lerp(green, Colors.black, .45)!;
    return Semantics(
      button: true,
      label: 'Play level ${widget.level}',
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? .96 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedBuilder(
            animation: widget.clock,
            builder: (context, child) => Transform.scale(
              scale: 1 + .016 * math.sin(widget.clock.value * math.pi * 4),
              child: child,
            ),
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
            Container(
              height: 88,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(green, Colors.white, .32)!, green],
                ),
                border: Border.all(color: _frame, width: 4),
                boxShadow: [
                  BoxShadow(color: dark, offset: const Offset(0, 6)),
                  BoxShadow(
                      color: green.withValues(alpha: .45), blurRadius: 24),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: widget.clock,
                      builder: (context, _) {
                        final p = (widget.clock.value * 2) % 1;
                        final x = -1.7 + 3.4 * math.min(1.0, p * 1.8);
                        return Align(
                          alignment: Alignment(x, 0),
                          child: Transform(
                            transform: Matrix4.skewX(-.4),
                            child: Container(
                              width: 46,
                              height: 90,
                              color: Colors.white.withValues(alpha: .24),
                            ),
                          ),
                        );
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 44),
                        const SizedBox(width: 8),
                        Stack(
                          children: [
                            _playText(Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 7
                              ..strokeJoin = StrokeJoin.round
                              ..color = const Color(0xFF2E7D12)),
                            _playText(Paint()
                              ..style = PaintingStyle.fill
                              ..color = Colors.white),
                            _playText(Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 1.5
                              ..color = Colors.white),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 22, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _frame, width: 2),
              ),
              child: Text(
                'LEVEL ${widget.level}',
                style: const TextStyle(
                  color: Color(0xFF5B3A1A),
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One layer of the PLAY lettering.
Widget _playText(Paint paint) => Text(
      'PLAY',
      style: TextStyle(
        foreground: paint,
        fontSize: 46,
        letterSpacing: 3,
        fontWeight: FontWeight.w900,
      ),
    );

/// A menu card with its picture floating above the top edge.
class _MenuTile extends StatefulWidget {
  const _MenuTile({
    required this.title,
    required this.asset,
    required this.fallback,
    required this.color,
    required this.badge,
    required this.clock,
    required this.phase,
    required this.compact,
    required this.onTap,
  });

  final String title;
  final String asset;
  final IconData fallback;
  final Color color;

  /// 0 hides the badge.
  final int badge;
  final Animation<double> clock;
  final double phase;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final dark = Color.lerp(color, Colors.black, .5)!;
    final picture = widget.compact ? 100.0 : 122.0;
    final body = widget.compact ? 96.0 : 112.0;
    final pop = widget.compact ? 28.0 : 34.0;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return Semantics(
      button: true,
      label: widget.badge > 0 ? '${widget.title}, new' : widget.title,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          transform: Matrix4.translationValues(0, _down ? 5 : 0, 0),
          height: body + pop,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: body,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color.lerp(color, Colors.white, .2)!, color],
                    ),
                    border: Border.all(color: _frame, width: 3),
                    boxShadow: [
                      BoxShadow(color: dark, offset: Offset(0, _down ? 1 : 6)),
                      BoxShadow(
                          color: color.withValues(alpha: .35), blurRadius: 18),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      children: [
                        // A light strip along the top edge, like glass.
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 28,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: .28),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                widget.title.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                        color: Colors.black38,
                                        offset: Offset(0, 2))
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AnimatedBuilder(
                  animation: widget.clock,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      0,
                      math.sin((widget.clock.value + widget.phase) *
                              math.pi *
                              2) *
                          3.5,
                    ),
                    child: child,
                  ),
                  child: Image.asset(
                    'assets/images/${widget.asset}.png',
                    height: picture,
                    cacheHeight: (picture * dpr).round(),
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => SizedBox(
                      height: picture,
                      child: Icon(widget.fallback,
                          color: Colors.white, size: picture * .6),
                    ),
                  ),
                ),
              ),
              if (widget.badge > 0)
                Positioned(
                  top: pop - 8,
                  right: -4,
                  child: AnimatedBuilder(
                    animation: widget.clock,
                    builder: (context, child) => Transform.scale(
                      scale: 1 + .12 * math.sin(widget.clock.value * math.pi * 4),
                      child: child,
                    ),
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 26, minHeight: 26),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        '${widget.badge}',
                        style: const TextStyle(
                          color: Colors.white,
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
      ),
    );
  }
}

/// The parchment banner behind the slogan, with a notch at each end.
class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..lineTo(w, 0)
      ..lineTo(w - 12, h / 2)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..lineTo(12, h / 2)
      ..close();
    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = const Color(0xFFF6DFAE));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFB98A45));
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// Text with a gradient fill and a dark outline.
class _StrokedText extends StatelessWidget {
  const _StrokedText(
    this.text, {
    required this.size,
    required this.spacing,
    required this.colors,
  });

  final String text;
  final double size;
  final double spacing;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    TextStyle style({Paint? stroke}) => TextStyle(
          fontSize: size,
          height: 1,
          letterSpacing: spacing,
          fontWeight: FontWeight.w900,
          color: stroke == null ? Colors.white : null,
          foreground: stroke,
        );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          style: style(
            stroke: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * .2
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF2A1560),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(rect),
          child: Text(text, style: style()),
        ),
      ],
    );
  }
}

/// A little star that fades in and out next to the logo.
class _Twinkle extends StatelessWidget {
  const _Twinkle({
    required this.clock,
    required this.phase,
    required this.size,
    required this.x,
    required this.y,
  });

  final Animation<double> clock;
  final double phase;
  final double size;
  final double x;
  final double y;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment(x, y),
        child: AnimatedBuilder(
          animation: clock,
          builder: (context, child) {
            final v = math.sin((clock.value * 2 + phase) * math.pi * 2).abs();
            return Opacity(
              opacity: .25 + .75 * v,
              child: Transform.scale(scale: .7 + .4 * v, child: child),
            );
          },
          child: Icon(Icons.auto_awesome,
              color: const Color(0xFFFFF3A6), size: size),
        ),
      );
}

/// The screen's contents rise into place when it opens.
class _Enter extends StatelessWidget {
  const _Enter({required this.delay, required this.child});

  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 500 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 30 * (1 - v)), child: child),
      ),
    );
  }
}