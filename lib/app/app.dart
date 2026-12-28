import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/progress_service.dart';
import 'routes.dart';
import 'theme.dart';

class ArrowRealmsApp extends StatelessWidget {
  const ArrowRealmsApp({super.key, required this.progress});

  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: progress,
      child: MaterialApp(
        title: 'Arrow Realms',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.data,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRoutes.generate,
      ),
    );
  }
}
