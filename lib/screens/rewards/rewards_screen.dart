
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/ads/ad_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/panels/themed_page.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    final nextMilestone =
        (progress.claimedMilestones + 1) *
            ProgressService.starsPerMilestone;

    final milestoneProgress =
        ((progress.totalStars -
                    progress.claimedMilestones *
                        ProgressService.starsPerMilestone)
                .clamp(0, ProgressService.starsPerMilestone)) /
            ProgressService.starsPerMilestone;

    return ThemedPage(
      title: 'Rewards',
      children: [
        _RewardHeader(
          coins: progress.coins,
          stars: progress.totalStars,
        ),
        const SizedBox(height: 22),

        const _SectionTitle(
          title: 'Daily Rewards',
          subtitle: 'Come back and collect your rewards',
          icon: Icons.card_giftcard_rounded,
        ),
        const SizedBox(height: 12),

        _DailyGiftCard(
          claimed: !progress.giftReady,
          onClaim: progress.giftReady
              ? progress.claimGift
              : null,
        ),

        const SizedBox(height: 14),

        _WatchAdCard(
          onWatch: () async {
            final earned =
                await AdService.instance.showRewarded();

            if (!context.mounted) return;

            if (earned) {
              progress.addCoins(30);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Ad not available right now. Please try again.',
                  ),
                ),
              );
            }
          },
        ),

        const SizedBox(height: 24),

        const _SectionTitle(
          title: 'Star Collection',
          subtitle: 'Earn stars by completing levels',
          icon: Icons.auto_awesome_rounded,
        ),
        const SizedBox(height: 12),

        _StarChestCard(
          totalStars: progress.totalStars,
          nextMilestone: nextMilestone,
          progress: milestoneProgress.toDouble(),
          ready: progress.milestoneReady,
          onClaim: progress.milestoneReady
              ? progress.claimMilestone
              : null,
        ),

        const SizedBox(height: 20),

        const _RewardTip(),

        const SizedBox(height: 12),
      ],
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
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF352080),
            Color(0xFF6540C8),
            Color(0xFF2879C9),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.22),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF211052).withOpacity(0.28),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Color(0xFFFFD85B),
                  size: 29,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR TREASURE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Rewards & Bonuses',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFD85B),
                size: 30,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(
                  icon: Icons.monetization_on_rounded,
                  label: 'YOUR COINS',
                  value: '$coins',
                  color: const Color(0xFFFFD34E),
                ),
              ),
              Container(
                width: 1,
                height: 42,
                color: Colors.white.withOpacity(0.22),
              ),
              Expanded(
                child: _HeaderStat(
                  icon: Icons.star_rounded,
                  label: 'TOTAL STARS',
                  value: '$stars',
                  color: const Color(0xFFFFE77A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 4),
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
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
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.panel.withOpacity(0.13),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            color: AppColors.panel,
            size: 22,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.panel,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.panel.withOpacity(0.72),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyGiftCard extends StatelessWidget {
  const _DailyGiftCard({
    required this.claimed,
    required this.onClaim,
  });

  final bool claimed;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return _RewardPanel(
      gradient: const [
        Color(0xFFFFF0D1),
        Color(0xFFFFDDA0),
      ],
      borderColor: const Color(0xFFFFB943),
      child: Row(
        children: [
          _RewardIcon(
            icon: Icons.card_giftcard_rounded,
            background: const Color(0xFFFFB83D),
            size: 58,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Gift',
                  style: TextStyle(
                    color: Color(0xFF633A13),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Row(
                  children: [
                    Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFD58A13),
                      size: 17,
                    ),
                    SizedBox(width: 4),
                    Text(
                      '25 Coins',
                      style: TextStyle(
                        color: Color(0xFF875014),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  claimed
                      ? 'Come back tomorrow!'
                      : 'Your daily treasure is ready',
                  style: const TextStyle(
                    color: Color(0xFF966B3C),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _RewardButton(
            label: claimed ? 'DONE' : 'CLAIM',
            color: claimed
                ? const Color(0xFF8A9A83)
                : const Color(0xFF32A94C),
            enabled: !claimed,
            onPressed: onClaim,
          ),
        ],
      ),
    );
  }
}

class _WatchAdCard extends StatelessWidget {
  const _WatchAdCard({
    required this.onWatch,
  });

  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    return _RewardPanel(
      gradient: const [
        Color(0xFFE2F3FF),
        Color(0xFFC8E7FF),
      ],
      borderColor: const Color(0xFF70B9F2),
      child: Row(
        children: [
          _RewardIcon(
            icon: Icons.play_circle_fill_rounded,
            background: const Color(0xFF378CE5),
            size: 58,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Watch & Earn',
                  style: TextStyle(
                    color: Color(0xFF164B82),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Row(
                  children: [
                    Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFD58A13),
                      size: 17,
                    ),
                    SizedBox(width: 4),
                    Text(
                      '30 Coins',
                      style: TextStyle(
                        color: Color(0xFF28659A),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Watch a short rewarded video',
                  style: TextStyle(
                    color: Color(0xFF47799F),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _RewardButton(
            label: 'WATCH',
            color: const Color(0xFF287FE0),
            onPressed: onWatch,
          ),
        ],
      ),
    );
  }
}

class _StarChestCard extends StatelessWidget {
  const _StarChestCard({
    required this.totalStars,
    required this.nextMilestone,
    required this.progress,
    required this.ready,
    required this.onClaim,
  });

  final int totalStars;
  final int nextMilestone;
  final double progress;
  final bool ready;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return _RewardPanel(
      gradient: const [
        Color(0xFFECE3FF),
        Color(0xFFD8C9FF),
      ],
      borderColor: const Color(0xFFA98AEF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RewardIcon(
                icon: Icons.inventory_2_rounded,
                background: const Color(0xFF8753D9),
                size: 58,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Star Chest',
                      style: TextStyle(
                        color: Color(0xFF432477),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Collect 15 stars to unlock',
                      style: TextStyle(
                        color: Color(0xFF7659A5),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: Color(0xFFD58A13),
                          size: 17,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '100 Coins',
                          style: TextStyle(
                            color: Color(0xFF704A9D),
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'STAR PROGRESS',
                style: TextStyle(
                  color: Color(0xFF62428E),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$totalStars / $nextMilestone',
                style: const TextStyle(
                  color: Color(0xFF62428E),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.75),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF8B55DC),
              ),
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: _RewardButton(
              label: ready ? 'CLAIM 100 COINS' : 'KEEP COLLECTING STARS',
              color: ready
                  ? const Color(0xFF35A94F)
                  : const Color(0xFF9274C4),
              enabled: ready,
              onPressed: onClaim,
              expanded: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardPanel extends StatelessWidget {
  const _RewardPanel({
    required this.gradient,
    required this.borderColor,
    required this.child,
  });

  final List<Color> gradient;
  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: borderColor.withOpacity(0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RewardIcon extends StatelessWidget {
  const _RewardIcon({
    required this.icon,
    required this.background,
    required this.size,
  });

  final IconData icon;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: background.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: 31,
      ),
    );
  }
}

class _RewardButton extends StatelessWidget {
  const _RewardButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.enabled = true,
    this.expanded = false,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 39,
      width: expanded ? double.infinity : null,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color.withOpacity(0.65),
          foregroundColor: Colors.white,
          elevation: enabled ? 3 : 0,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

class _RewardTip extends StatelessWidget {
  const _RewardTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.panel.withOpacity(0.10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.panel.withOpacity(0.12),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lightbulb_rounded,
            color: Color(0xFFFFA927),
            size: 23,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Complete levels and collect stars to unlock more treasure!',
              style: TextStyle(
                color: AppColors.panel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
