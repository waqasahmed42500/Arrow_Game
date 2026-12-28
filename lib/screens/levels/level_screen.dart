import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/generator/difficulty_director.dart';
import '../../services/progress/progress_service.dart';
import '../worlds/world_screen.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key, required this.world});

  final int world;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  static const _height = 104.0;
  static const _width = 80.0;
  static const _bends = [-.6, -.2, .2, .6, .2, -.2];
  static const _scenery = [
    [Icons.park, Icons.local_florist, Icons.castle],
    [Icons.wb_sunny, Icons.landscape, Icons.temple_hindu],
    [Icons.ac_unit, Icons.terrain, Icons.cabin],
  ];

  late final int _first = widget.world * World.levelCount + 1;

  /// Opens the map at the player's current level.
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: max(
            0,
            min(context.read<ProgressService>().unlocked - _first,
                    World.levelCount - 1) -
                2) *
        _height,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final info = World.all[widget.world];
    var stars = 0;
    for (var i = 0; i < World.levelCount; i++) {
      stars += progress.starsFor(_first + i);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(info.name),
        actions: [
          const Icon(Icons.star, color: AppColors.gold),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 16),
            child: Center(child: Text('$stars/${World.levelCount * 3}')),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: info.colors,
          ),
        ),
        // The path climbs upward, starting from the bottom of the screen.
        child: ListView.builder(
          controller: _scroll,
          reverse: true,
          padding: const EdgeInsets.symmetric(vertical: 24),
          itemExtent: _height,
          itemCount: World.levelCount,
          itemBuilder: (context, i) {
            final number = _first + i;
            final bend = _bends[i % _bends.length];
            final icons = _scenery[widget.world];
            return CustomPaint(
              painter: _PathPainter(
                bend: bend,
                below: i > 0 ? _bends[(i - 1) % _bends.length] : null,
                above: i < World.levelCount - 1
                    ? _bends[(i + 1) % _bends.length]
                    : null,
                reached: number <= progress.unlocked,
                reachedAbove: number < progress.unlocked,
              ),
              child: Stack(
                children: [
                  // Scenery sits on the side away from the path.
                  Align(
                    alignment: Alignment(bend > 0 ? -.85 : .85, 0),
                    child: Icon(icons[i % icons.length],
                        size: i.isEven ? 56 : 36,
                        color: Colors.white.withValues(alpha: .3)),
                  ),
                  Align(
                    alignment: Alignment(bend, 0),
                    child: SizedBox(
                        width: _width,
                        child: _node(context, progress, number)),
                  ),
                ],
              ),
            );
          },
        ),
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

  Widget _node(BuildContext context, ProgressService progress, int number) {
    final open = number <= progress.unlocked;
    final current = number == progress.unlocked;
    return GestureDetector(
      onTap: open
          ? () => Navigator.pushNamed(context, AppRoutes.gameplay,
              arguments: number)
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
            radius: current ? 36 : 30,
            backgroundColor: current
                ? AppColors.gold
                : open
                    ? AppColors.blue
                    : Colors.blueGrey,
            child: open
                ? Text('$number',
                    style: Theme.of(context).textTheme.titleLarge)
                : const Icon(Icons.lock, color: Colors.white),
              ),
              if (_badge(number) != null)
                Positioned(right: -6, top: -6, child: _badge(number)!),
            ],
          ),
          // Always the same height, so every circle lines up with the path.
          SizedBox(
            height: 18,
            child: open
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var s = 0; s < 3; s++)
                        Icon(
                          s < progress.starsFor(number)
                              ? Icons.star
                              : Icons.star_border,
                          size: 18,
                          color: AppColors.gold,
                        ),
                    ],
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// Half of the road to the level below and half to the level above.
class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.bend,
    required this.below,
    required this.above,
    required this.reached,
    required this.reachedAbove,
  });

  final double bend;
  final double? below;
  final double? above;
  final bool reached;
  final bool reachedAbove;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double b) =>
        (b + 1) / 2 * (size.width - _LevelScreenState._width) +
        _LevelScreenState._width / 2;
    final centre = Offset(x(bend), size.height / 2 - 9);
    void road(double other, double dy, bool done) {
      final end = Offset((centre.dx + x(other)) / 2, centre.dy + dy);
      canvas.drawLine(
        centre,
        end,
        Paint()
          ..color = done ? AppColors.gold : Colors.white.withValues(alpha: .45)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }

    if (below != null) road(below!, size.height / 2, reached);
    if (above != null) road(above!, -size.height / 2, reachedAbove);
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.bend != bend ||
      old.reached != reached ||
      old.reachedAbove != reachedAbove;
}
