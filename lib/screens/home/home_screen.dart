import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _menu = [
    ('Play', Icons.play_arrow_rounded, AppColors.green, AppRoutes.worlds),
    ('Daily challenge', Icons.calendar_month, AppColors.purple, AppRoutes.daily),
    ('Rewards', Icons.card_giftcard, AppColors.red, AppRoutes.rewards),
    ('Themes', Icons.palette, AppColors.purple, AppRoutes.themes),
    ('Shop', Icons.shopping_cart, AppColors.orange, AppRoutes.shop),
    ('Settings', Icons.settings, AppColors.blue, AppRoutes.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: context.watch<ProgressService>().background,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Text('Arrow Realms',
                      style: Theme.of(context).textTheme.displaySmall,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  for (final (label, icon, color, route) in _menu) ...[
                    GlossyButton(
                      label: label,
                      icon: icon,
                      color: color,
                      onPressed: () => Navigator.pushNamed(context, route),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
