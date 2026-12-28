import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/panels/themed_page.dart';

class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key});

  /// Same puzzle for the whole day, between levels 30 and 89.
  static int get level =>
      30 + DateTime.now().difference(DateTime(2026)).inDays.abs() % 60;

  @override
  Widget build(BuildContext context) {
    final done = context.watch<ProgressService>().dailyDone;
    return ThemedPage(title: 'Daily challenge', children: [
      const Icon(Icons.calendar_month, size: 120, color: Colors.white),
      Text(
        done
            ? 'Done for today. Come back tomorrow.'
            : 'Solve today’s puzzle to earn 50 coins.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 32),
      if (!done)
        GlossyButton(
          label: 'Start',
          icon: Icons.play_arrow,
          color: AppColors.purple,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.gameplay,
              arguments: 'daily'),
        ),
    ]);
  }
}
