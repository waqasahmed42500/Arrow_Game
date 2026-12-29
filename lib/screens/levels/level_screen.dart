import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/generator/difficulty_director.dart';
import '../../services/audio/audio_service.dart';
import '../../services/progress/progress_service.dart';
import '../worlds/world_screen.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key, required this.world});

  final int world;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen>
    with SingleTickerProviderStateMixin {
  static const _step = 118.0;
  static const _bottom = 110.0;
  static const _top = 330.0;

  late final _bounce = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  ScrollController? _scroll;

  late final int _first = widget.world * World.levelCount + 1;

  /// Only Fantasy Valley has its pictures so far.
  bool get _art => widget.world == 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bounce.stop();
    } else if (!_bounce.isAnimating) {
      _bounce.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  Widget _image(String name, double size) => Image.asset(
        'assets/images/$name.png',
        width: size,
        height: size,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      );

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final info = World.all[widget.world];
    var stars = 0;
    for (var i = 0; i < World.levelCount; i++) {
      stars += progress.starsFor(_first + i);
    }
    return Scaffold(
      backgroundColor: info.colors.last,
      body: Stack(
        children: [
          LayoutBuilder(builder: (context, box) => _map(box, progress, info)),
          SafeArea(child: _header(info, stars)),
        ],
      ),
    );
  }

  /// The whole world on one tall canvas; level 1 is at the bottom.
  Widget _map(BoxConstraints box, ProgressService progress, World info) {
    final w = box.maxWidth;
    const height = _bottom + _top + (World.levelCount - 1) * _step;
    final points = [
      for (var i = 0; i < World.levelCount; i++)
        Offset(w * (.5 + .25 * sin(i * 1.05)), height - _bottom - i * _step),
    ];
    final at = (progress.unlocked - _first).clamp(0, World.levelCount - 1);
    _scroll ??= ScrollController(
      initialScrollOffset: (_bottom + at * _step - box.maxHeight * .45)
          .clamp(0.0, max(0.0, height - box.maxHeight))
          .toDouble(),
    );

    // Scenery stands on the side away from the road.
    Widget prop(String name, int i, double size) {
      final x = points[i].dx < w / 2 ? w * .8 : w * .2;
      return Positioned(
        left: x - size / 2,
        top: points[i].dy - size * .6,
        child: IgnorePointer(child: _image(name, size)),
      );
    }

    return SingleChildScrollView(
      controller: _scroll,
      reverse: true,
      child: Container(
        width: w,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: info.colors,
          ),
          image: _art
              ? const DecorationImage(
                  image: AssetImage('assets/images/map_bg_fantasy.png'),
                  fit: BoxFit.fitWidth,
                  repeat: ImageRepeat.repeatY,
                  alignment: Alignment.bottomCenter,
                )
              : null,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _RoadPainter(points, at)),
              ),
            ),
            if (_art)
              Positioned(
                left: w * .2,
                top: 80,
                child: _image('prop_fantasy_house', w * .6),
              ),
            // Far things first, so nearer ones overlap them.
            for (var i = World.levelCount - 1; i >= 0; i--) ...[
              if (_art && i % 10 == 4)
                prop('prop_fantasy_house', i, w * .54)
              else if (_art && i.isEven)
                prop(
                    i % 4 == 0 ? 'prop_fantasy_flowers' : 'prop_fantasy_tree',
                    i,
                    w * (i % 4 == 0 ? .44 : .52))
              else if (_art)
                // Small flower patches fill the gaps between big scenery.
                prop('prop_fantasy_flowers', i, w * .24),
              _node(progress, _first + i, points[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(World info, int stars) {
    Widget plank(Widget child) => Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF3B2A78),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold, width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black38, offset: Offset(0, 4))
            ],
          ),
          child: child,
        );
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Colors.white, fontWeight: FontWeight.w900);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: plank(const Icon(Icons.arrow_back, color: Colors.white)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: plank(FittedBox(
                fit: BoxFit.scaleDown, child: Text(info.name, style: style))),
          ),
          const SizedBox(width: 8),
          plank(Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.star, color: AppColors.gold),
            const SizedBox(width: 4),
            Text('$stars/${World.levelCount * 3}', style: style),
          ])),
        ],
      ),
    );
  }

  /// A small mark that warns of hard levels and promises a breather.
  static Widget? _badge(int number) {
    if (number <= 5) return null;
    final (icon, colour) = switch (DifficultyDirector.base(number)) {
      Pace.hard || Pace.boss => (Icons.local_fire_department, AppColors.orange),
      Pace.extreme => (Icons.dangerous, AppColors.red),
      Pace.relief => (Icons.spa, AppColors.green),
      _ => (null, Colors.white),
    };
    if (icon == null) return null;
    return CircleAvatar(
      radius: 12,
      backgroundColor: Colors.white,
      child: Icon(icon, size: 16, color: colour),
    );
  }

  Widget _node(ProgressService progress, int number, Offset centre) {
    final open = number <= progress.unlocked;
    final current = number == progress.unlocked;
    final size = current ? 128.0 : 104.0;
    final image = current
        ? 'map_node_current'
        : open
            ? 'map_node_open'
            : 'map_node_locked';
    final badge = _badge(number);
    Widget body = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _image(image, size),
          // The number sits on the top face of the pedestal.
          Align(
            alignment: const Alignment(0, -.2),
            child: open
                ? Text(
                    '$number',
                    style: TextStyle(
                      fontSize: size * .24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: const [
                        Shadow(color: Color(0xFF4A2A00), offset: Offset(0, 2)),
                        Shadow(color: Color(0xFF4A2A00), blurRadius: 6),
                      ],
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock,
                          color: Colors.white70, size: size * .18),
                      Text('$number',
                          style: TextStyle(
                              fontSize: size * .15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                    ],
                  ),
          ),
          if (open && !current)
            Align(
              alignment: const Alignment(0, .92),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var s = 0; s < 3; s++)
                    Icon(
                      Icons.star_rounded,
                      size: s == 1 ? 26 : 22,
                      color: s < progress.starsFor(number)
                          ? AppColors.gold
                          : Colors.black38,
                      shadows: const [Shadow(blurRadius: 3)],
                    ),
                ],
              ),
            ),
          if (badge != null) Positioned(right: 12, top: 18, child: badge),
          if (current)
            const Positioned(
              left: 0,
              right: 0,
              top: -24,
              child: Center(
                child: Chip(
                  label: Text('PLAY',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                  backgroundColor: AppColors.red,
                ),
              ),
            ),
        ],
      ),
    );
    if (current) {
      body = AnimatedBuilder(
        animation: _bounce,
        child: body,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -8 * Curves.easeInOut.transform(_bounce.value)),
          child: child,
        ),
      );
    }
    return Positioned(
      left: centre.dx - size / 2,
      top: centre.dy - size / 2,
      child: Semantics(
        button: true,
        enabled: open,
        label: 'Level $number',
        child: GestureDetector(
          onTap: () {
            AudioService.instance.play(open ? Sfx.tap : Sfx.error);
            if (open) {
              Navigator.pushNamed(context, AppRoutes.gameplay,
                  arguments: number);
            }
          },
          child: body,
        ),
      ),
    );
  }
}

/// A winding dirt road; the part already unlocked has golden stones.
class _RoadPainter extends CustomPainter {
  const _RoadPainter(this.points, this.reached);

  final List<Offset> points;
  final int reached;

  Path _path(int from, int to) {
    final path = Path()..moveTo(points[from].dx, points[from].dy);
    for (var i = from + 1; i <= to; i++) {
      final a = points[i - 1];
      final b = points[i];
      final mid = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;
    final road = _path(0, points.length - 1);
    canvas.drawPath(road, stroke(const Color(0x55000000), 46));
    canvas.drawPath(road, stroke(const Color(0xFF8D6A3F), 42));
    canvas.drawPath(road, stroke(const Color(0xFFE7C98E), 32));
    void stones(Path path, Color color) {
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 22) {
          canvas.drawPath(metric.extractPath(d, d + 5), stroke(color, 9));
        }
      }
    }

    stones(road, const Color(0xFFBFA272));
    if (reached > 0) stones(_path(0, reached), AppColors.gold);
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.reached != reached || old.points.first != points.first;
}