import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/generator/difficulty_director.dart';
import '../../services/progress/progress_service.dart';
import '../worlds/world_screen.dart';

class LevelScreen extends StatelessWidget {
  const LevelScreen({super.key, required this.world});

  final int world;

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final info = World.all[world];
    return Scaffold(
      appBar: AppBar(title: Text(info.name)),
      body: Container(
        decoration:
            BoxDecoration(gradient: LinearGradient(colors: info.colors)),
        // The path climbs upward, starting from the bottom of the screen.
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(vertical: 24),
          itemCount: World.levelCount,
          itemBuilder: (context, i) {
            final number = world * World.levelCount + i + 1;
            const bends = [-.6, -.2, .2, .6, .2, -.2];
            return SizedBox(
              height: 104,
              child: Align(
                alignment: Alignment(bends[i % bends.length], 0),
                child: _node(context, progress, number),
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
          if (open)
            Row(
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
            ),
        ],
      ),
    );
  }
}
