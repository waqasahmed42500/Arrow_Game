
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/ads/ad_service.dart';
import '../../services/progress/progress_service.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    final next = (progress.claimedMilestones + 1) *
        ProgressService.starsPerMilestone;

    final currentMilestoneStars =
        progress.totalStars -
            progress.claimedMilestones *
                ProgressService.starsPerMilestone;

    final starProgress = (currentMilestoneStars /
            ProgressService.starsPerMilestone)
        .clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF171B32),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171B32),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Rewards',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: AppColors.tile,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.monetization_on,
                    color: AppColors.gold, size: 19),
                const SizedBox(width: 6),
                Text(
                  '${progress.coins}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          _RewardHeader(
            coins: progress.coins,
            stars: progress.totalStars,
          ),

          const SizedBox(height: 26),

          const _SectionTitle(
            title: 'Daily Rewards',
            subtitle: 'Collect free coins every day',
          ),

          const SizedBox(height: 12),

          _RewardCard(
            icon: Icons.card_giftcard_rounded,
            iconColor: AppColors.orange,
            title: 'Daily Gift',
            description: 'Claim your daily bonus',
            reward: '+25 Coins',
            buttonText:
                progress.giftReady ? 'Claim' : 'Claimed',
            enabled: progress.giftReady,
            onPressed: progress.giftReady
                ? progress.claimGift
                : null,
          ),

          const SizedBox(height: 12),

          _RewardCard(
            icon: Icons.play_circle_fill_rounded,
            iconColor: AppColors.green,
            title: 'Watch & Earn',
            description: 'Watch a short video to earn coins',
            reward: '+30 Coins',
            buttonText: 'Watch',
            enabled: true,
            onPressed: () async {
              final earned =
                  await AdService.instance.showRewarded();

              if (earned) {
                progress.addCoins(30);
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ad not available right now.',
                    ),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 26),

          const _SectionTitle(
            title: 'Star Collection',
            subtitle: 'Complete levels to unlock star chests',
          ),

          const SizedBox(height: 12),

          _StarChestCard(
            totalStars: progress.totalStars,
            nextStars: next,
            progress: starProgress,
            canClaim: progress.milestoneReady,
            onClaim: progress.milestoneReady
                ? progress.claimMilestone
                : null,
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF222945),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: AppColors.gold,
                  size: 22,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tip: Earn more stars by completing levels '
                    'with fewer mistakes.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardHeader extends StatelessWidget {
  const _RewardHeader({
    required this.coins,
    required this.stars,
  });

  final int coins;
  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF29234F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: AppColors.gold,
            size: 48,
          ),
          const SizedBox(height: 10),
          const Text(
            'Your Rewards',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Keep playing and collect more rewards!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  icon: Icons.monetization_on_rounded,
                  value: '$coins',
                  label: 'Total Coins',
                  color: AppColors.gold,
                ),
              ),
              Container(
                width: 1,
                height: 42,
                color: Colors.white12,
              ),
              Expanded(
                child: _StatItem(
                  icon: Icons.star_rounded,
                  value: '$stars',
                  label: 'Total Stars',
                  color: AppColors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 23),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.reward,
    required this.buttonText,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final String reward;
  final String buttonText;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF232B4A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: iconColor, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  reward,
                  style: TextStyle(
                    color: iconColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor:
                  enabled ? iconColor : Colors.white12,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white12,
              disabledForegroundColor: Colors.white38,
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 10,
              ),
              minimumSize: const Size(0, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              buttonText,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarChestCard extends StatelessWidget {
  const _StarChestCard({
    required this.totalStars,
    required this.nextStars,
    required this.progress,
    required this.canClaim,
    required this.onClaim,
  });

  final int totalStars;
  final int nextStars;
  final double progress;
  final bool canClaim;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF29234F),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: AppColors.gold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Star Chest',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Collect 15 stars to unlock',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                '+100 Coins',
                style: TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Star Progress',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$totalStars / $nextStars',
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.black26,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.gold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onClaim,
              style: FilledButton.styleFrom(
                backgroundColor:
                    canClaim ? AppColors.gold : Colors.white12,
                foregroundColor:
                    canClaim ? const Color(0xFF302344) : Colors.white38,
                disabledBackgroundColor: Colors.white12,
                disabledForegroundColor: Colors.white38,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                canClaim ? 'CLAIM STAR CHEST' : 'KEEP COLLECTING STARS',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
