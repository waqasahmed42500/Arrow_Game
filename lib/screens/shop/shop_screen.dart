import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/purchases/purchase_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/panels/themed_page.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  static const _goods = [
    (PowerUp.hint, 'Hint', Icons.lightbulb, 40),
    (PowerUp.undo, 'Undo', Icons.undo, 30),
    (PowerUp.bomb, 'Bomb', Icons.brightness_7, 80),
    (PowerUp.shuffle, 'Shuffle', Icons.shuffle, 60),
  ];

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    return ThemedPage(title: 'Shop', children: [
      if (!progress.adsRemoved) ...[
        Card(
          child: ListTile(
            leading: const Icon(Icons.block),
            title: const Text('Remove ads'),
            subtitle: const Text('No full-screen ads between levels'),
            trailing: FilledButton(
              onPressed: () async {
                final message = await PurchaseService.instance.buy();
                if (message != null && context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(message)));
                }
              },
              child: const Text('Buy'),
            ),
          ),
        ),
        TextButton(
          onPressed: PurchaseService.instance.restore,
          child: const Text('Restore purchase'),
        ),
      ],
      for (final (item, name, icon, price) in _goods)
        Card(
          child: ListTile(
            leading: Icon(icon),
            title: Text(name),
            subtitle: Text('You have ${progress.count(item)}'),
            trailing: FilledButton(
              onPressed: progress.coins >= price
                  ? () => progress.buy(item, price)
                  : null,
              child: Text('$price coins'),
            ),
          ),
        ),
    ]);
  }
}
