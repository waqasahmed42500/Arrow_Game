import 'package:flutter/material.dart';

import '../screens/daily/daily_screen.dart';
import '../screens/gameplay/gameplay_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/levels/level_screen.dart';
import '../screens/rewards/rewards_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/shop/shop_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/themes/themes_screen.dart';
import '../screens/worlds/world_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const home = '/home';
  static const worlds = '/worlds';
  static const levels = '/levels';
  static const gameplay = '/gameplay';
  static const daily = '/daily';
  static const rewards = '/rewards';
  static const themes = '/themes';
  static const shop = '/shop';
  static const settings = '/settings';

  static Route<dynamic> generate(RouteSettings route) {
    final argument = route.arguments;
    final number = argument is int ? argument : null;
    return PageRouteBuilder(
      settings: route,
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .05), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      pageBuilder: (_, __, ___) => switch (route.name) {
        splash => const SplashScreen(next: HomeScreen()),
        home => const HomeScreen(),
        worlds => const WorldScreen(),
        levels => LevelScreen(world: number ?? 0),
        gameplay => GameplayScreen(
            startLevel: number ?? 1,
            daily: argument == 'daily',
          ),
        daily => const DailyScreen(),
        rewards => const RewardsScreen(),
        themes => const ThemesScreen(),
        shop => const ShopScreen(),
        AppRoutes.settings => const SettingsScreen(),
        _ => const HomeScreen(),
      },
    );
  }
}
