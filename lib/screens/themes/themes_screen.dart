import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/panels/themed_page.dart';

class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    return ThemedPage(title: 'Themes', children: [
      for (var i = 0; i < GameBackground.all.length; i++)
        Card(
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: GameBackground.all[i].decoration,
            ),
            title: Text(GameBackground.all[i].name),
            subtitle: Text(progress.ownedThemes.contains(i)
                ? 'Owned'
                : '${GameBackground.all[i].price} coins'),
            trailing: progress.theme == i
                ? const Icon(Icons.check_circle, color: AppColors.green)
                : null,
            onTap: () {
              if (!progress.chooseTheme(i)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Not enough coins yet.')),
                );
              }
            },
          ),
        ),
    ]);
  }
}
