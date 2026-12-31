import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/progress/progress_service.dart';
import '../../app/theme.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/popups/game_popup.dart';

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
                builder: (dialog) => Dialog(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  insetPadding: const EdgeInsets.all(12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GamePopup(
                      title: 'RESET PROGRESS?',
                      accent: AppColors.red,
                      emblemHeight: 80,
                      emblem: const PopupBadge(
                          icon: Icons.delete_rounded, color: AppColors.red),
                      children: [
                        const PopupText(
                            'All stars, coins and power-ups will be lost.'),
                        const SizedBox(height: 16),
                        GlossyButton(
                          label: 'Cancel',
                          icon: Icons.close_rounded,
                          color: AppColors.green,
                          onPressed: () => Navigator.pop(dialog, false),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialog, true),
                          child: const Text('Reset',
                              style: TextStyle(color: Colors.white70)),
                        ),
                      ],
                    ),
                  ),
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