import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/progress/progress_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Sound effects'),
            value: progress.sound,
            onChanged: progress.setSound,
          ),
          SwitchListTile(
            title: const Text('Music'),
            value: progress.music,
            onChanged: progress.setMusic,
          ),
          SwitchListTile(
            title: const Text('Vibration'),
            value: progress.haptics,
            onChanged: progress.setHaptics,
          ),
          ListTile(
            title: const Text('Reset progress'),
            leading: const Icon(Icons.delete_outline),
            onTap: () async {
              final sure = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: const Text('Reset all progress?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              );
              if (sure == true) progress.reset();
            },
          ),
        ],
      ),
    );
  }
}
