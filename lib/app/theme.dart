import 'package:flutter/material.dart';

/// Colours taken from the reference art: sky, royal panels, candy buttons.
class AppColors {
  static const skyTop = Color(0xFF2E8BE8);
  static const skyBottom = Color(0xFFBDE8FF);
  static const panel = Color(0xFF2B2170);
  static const tile = Color(0xFF232B4A);
  static const green = Color(0xFF4CC91F);
  static const blue = Color(0xFF1E7BF0);
  static const purple = Color(0xFF8B35E8);
  static const orange = Color(0xFFF59313);
  static const red = Color(0xFFEB3B3B);
  static const gold = Color(0xFFFFC928);
}

class AppTheme {
  static ThemeData get data => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.blue),
        scaffoldBackgroundColor: AppColors.skyTop,
        textTheme: const TextTheme(
          displaySmall: TextStyle(
            color: Colors.white,
            fontSize: 40,
            fontWeight: FontWeight.w900,
            shadows: [Shadow(color: AppColors.panel, offset: Offset(0, 3))],
          ),
          titleLarge: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
          bodyLarge: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );

  static const skyGradient = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [AppColors.skyTop, AppColors.skyBottom],
    ),
  );
}

class GameBackground {
  const GameBackground(this.name, this.top, this.bottom, this.price);
  final String name;
  final Color top;
  final Color bottom;
  final int price;

  BoxDecoration get decoration => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
      );

  static const all = [
    GameBackground('Sky', AppColors.skyTop, AppColors.skyBottom, 0),
    GameBackground('Desert', Color(0xFFC4621A), Color(0xFFFFD79A), 200),
    GameBackground('Frozen', Color(0xFF3567C9), Color(0xFFD6F3FF), 300),
    GameBackground('Night', Color(0xFF12103A), Color(0xFF5B3A9E), 400),
  ];
}
