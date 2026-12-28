import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/progress/progress_service.dart';

/// Page with a title, the coin balance and the chosen background.
class ThemedPage extends StatelessWidget {
  const ThemedPage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text('${progress.coins} coins'),
          ),
        ],
      ),
      body: Container(
        decoration: progress.background,
        child: ListView(padding: const EdgeInsets.all(20), children: children),
      ),
    );
  }
}
