import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';

class World {
  const World(this.name, this.icon, this.colors);
  final String name;
  final IconData icon;
  final List<Color> colors;

  static const levelCount = 40;
  static const all = [
    World('Fantasy Valley', Icons.castle,
        [Color(0xFF6FD34A), Color(0xFF1F8F5F)]),
    World('Desert Kingdom', Icons.wb_sunny,
        [Color(0xFFFFB347), Color(0xFFC4621A)]),
    World('Frozen Mountains', Icons.ac_unit,
        [Color(0xFF8FD8FF), Color(0xFF3567C9)]),
  ];
}

class WorldScreen extends StatelessWidget {
  const WorldScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final unlocked = context.watch<ProgressService>().unlocked;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a world')),
      body: Container(
        decoration: AppTheme.skyGradient,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (var i = 0; i < World.all.length; i++)
              _card(context, i, unlocked > i * World.levelCount),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, int index, bool open) {
    final world = World.all[index];
    final first = index * World.levelCount + 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: open
            ? () => Navigator.pushNamed(context, AppRoutes.levels,
                arguments: index)
            : null,
        child: Opacity(
          opacity: open ? 1 : .55,
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(colors: world.colors),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(open ? world.icon : Icons.lock,
                    size: 56, color: Colors.white),
                Text(world.name,
                    style: Theme.of(context).textTheme.titleLarge),
                Text('Levels $first to ${first + World.levelCount - 1}',
                    style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
