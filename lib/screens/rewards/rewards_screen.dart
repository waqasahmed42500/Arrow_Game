import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/ads/ad_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/panels/themed_page.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final next = (progress.claimedMilestones + 1) *
        ProgressService.starsPerMilestone;
    return ThemedPage(title: 'Rewards', children: [
      Card(
        child: ListTile(
          leading: const Icon(Icons.ondemand_video),
          title: const Text('Watch an ad: 30 coins'),
          trailing: FilledButton(
            onPressed: () async {
              final earned = await AdService.instance.showRewarded();
              if (earned) {
                progress.addCoins(30);
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Ad not available right now.')));
              }
            },
            child: const Text('Watch'),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.card_giftcard),
          title: const Text('Daily gift: 25 coins'),
          trailing: FilledButton(
            onPressed: progress.giftReady ? progress.claimGift : null,
            child: Text(progress.giftReady ? 'Claim' : 'Claimed'),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.star),
          title: const Text('Star chest: 100 coins'),
          subtitle: Text('${progress.totalStars} of $next stars'),
          trailing: FilledButton(
            onPressed:
                progress.milestoneReady ? progress.claimMilestone : null,
            child: const Text('Claim'),
          ),
        ),
      ),
    ]);
  }
}
