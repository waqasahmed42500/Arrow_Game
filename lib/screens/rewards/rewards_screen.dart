
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/ads/ad_service.dart';
import '../../services/progress/progress_service.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  static const _background = Color(0xFF171D32);
  static const _card = Color(0xFF252B43);

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    final starsTowardNext = (progress.totalStars -
            progress.claimedMilestones * ProgressService.starsPerMilestone)
        .clamp(0, ProgressService.starsPerMilestone);

    final starsNeeded =
        ProgressService.starsPerMilestone - starsTowardNext;

    final milestoneProgress =
        starsTowardNext / ProgressService.starsPerMilestone;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Rewards',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 17),
            child: Center(
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: AppColors.gold,
                    size: 23,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${progress.coins}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          _RewardsOverview(
            totalStars: progress.totalStars,
            claimedMilestones: progress.claimedMilestones,
          ),

          const SizedBox(height: 27),

          const _SectionTitle(
            title: 'Daily Gift',
            subtitle: 'Come back every day to collect your free coins.',
          ),
          const SizedBox(height: 13),

          _DailyGiftCard(
            giftReady: progress.giftReady,
            onClaim: () {
              if (!progress.giftReady) return;

              progress.claimGift();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Daily gift claimed! You earned 25 coins.'),
                ),
              );
            },
          ),

          const SizedBox(height: 27),

          const _SectionTitle(
            title: 'Free Coins',
            subtitle: 'Watch a short video and earn extra coins.',
          ),
          const SizedBox(height: 13),

          _WatchRewardCard(
            onWatch: () async {
              try {
                final earned =
                    await AdService.instance.showRewarded();

                if (!context.mounted) return;

                if (earned) {
                  progress.addCoins(30);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You earned 30 coins!'),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Ad is not available right now. Please try again.',
                      ),
                    ),
                  );
                }
              } catch (_) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Could not load the ad. Please try again.',
                    ),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 27),

          const _SectionTitle(
            title: 'Star Collection',
            subtitle: 'Complete levels and collect stars to unlock chests.',
          ),
          const SizedBox(height: 13),

          _StarChestCard(
            stars: starsTowardNext,
            starsNeeded: starsNeeded,
            progress: milestoneProgress,
            ready: progress.milestoneReady,
            onClaim: () {
              if (!progress.milestoneReady) return;

              progress.claimMilestone();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Star Chest claimed! You earned 100 coins.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// REWARDS OVERVIEW
// --------------------------------------------------

class _RewardsOverview extends StatelessWidget {
  const _RewardsOverview({
    required this.totalStars,
    required this.claimedMilestones,
  });

  final int totalStars;
  final int claimedMilestones;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RewardsScreen._card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.purple.withValues(alpha: 0.38),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  color: AppColors.purple.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.card_giftcard_rounded,
                  color: AppColors.purple,
                  size: 30,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rewards Center',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Play, collect stars and earn coins.',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 19),

          Row(
            children: [
              Expanded(
                child: _OverviewStat(
                  icon: Icons.star_rounded,
                  color: AppColors.gold,
                  label: 'TOTAL STARS',
                  value: '$totalStars',
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _OverviewStat(
                  icon: Icons.workspace_premium_rounded,
                  color: AppColors.purple,
                  label: 'CHESTS CLAIMED',
                  value: '$claimedMilestones',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewStat extends StatelessWidget {
  const _OverviewStat({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 23,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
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

// --------------------------------------------------
// SECTION TITLE
// --------------------------------------------------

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
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// DAILY GIFT CARD
// --------------------------------------------------

class _DailyGiftCard extends StatelessWidget {
  const _DailyGiftCard({
    required this.giftReady,
    required this.onClaim,
  });

  final bool giftReady;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: RewardsScreen._card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.35),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 13,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RewardIconBox(
                icon: Icons.card_giftcard_rounded,
                color: AppColors.gold,
                size: 54,
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Gift',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Your daily free reward',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const _CoinRewardBadge(amount: 25),
            ],
          ),

          const SizedBox(height: 17),

          _RewardActionButton(
            text: giftReady ? 'CLAIM 25 COINS' : 'CLAIMED TODAY',
            icon: giftReady
                ? Icons.card_giftcard_rounded
                : Icons.check_circle_rounded,
            color: giftReady ? AppColors.gold : Colors.white24,
            foreground: giftReady
                ? RewardsScreen._background
                : Colors.white60,
            height: 58,
            onPressed: giftReady ? onClaim : null,
          ),

          const SizedBox(height: 9),

          Center(
            child: Text(
              giftReady
                  ? 'Your daily gift is ready to collect.'
                  : 'You have already collected today’s gift.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// WATCH AD REWARD CARD
// --------------------------------------------------

class _WatchRewardCard extends StatefulWidget {
  const _WatchRewardCard({required this.onWatch});

  final Future<void> Function() onWatch;

  @override
  State<_WatchRewardCard> createState() => _WatchRewardCardState();
}

class _WatchRewardCardState extends State<_WatchRewardCard> {
  bool _loading = false;

  Future<void> _handleWatch() async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      await widget.onWatch();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: RewardsScreen._card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.36),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 13,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RewardIconBox(
                icon: Icons.play_circle_fill_rounded,
                color: AppColors.green,
                size: 54,
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '+30 Coins',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Watch a rewarded video',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.monetization_on_rounded,
                color: AppColors.gold,
                size: 27,
              ),
            ],
          ),

          const SizedBox(height: 17),

          _RewardActionButton(
            text: _loading ? 'LOADING AD...' : 'WATCH VIDEO & EARN 30 COINS',
            icon: Icons.play_arrow_rounded,
            color: AppColors.green,
            foreground: Colors.white,
            height: 58,
            loading: _loading,
            onPressed: _loading ? null : _handleWatch,
          ),

          const SizedBox(height: 9),

          const Center(
            child: Text(
              'Coins are added after you earn the video reward.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// STAR CHEST CARD
// --------------------------------------------------

class _StarChestCard extends StatelessWidget {
  const _StarChestCard({
    required this.stars,
    required this.starsNeeded,
    required this.progress,
    required this.ready,
    required this.onClaim,
  });

  final int stars;
  final int starsNeeded;
  final double progress;
  final bool ready;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: RewardsScreen._card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.purple.withValues(alpha: 0.4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 13,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RewardIconBox(
                icon: Icons.workspace_premium_rounded,
                color: AppColors.purple,
                size: 55,
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Star Chest',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Collect 15 stars to unlock',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const _CoinRewardBadge(amount: 100),
            ],
          ),

          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'CHEST PROGRESS',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$stars / ${ProgressService.starsPerMilestone} STARS',
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 11,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.gold,
              ),
            ),
          ),

          const SizedBox(height: 11),

          Row(
            children: [
              Icon(
                ready ? Icons.check_circle_rounded : Icons.info_outline,
                color: ready ? AppColors.green : Colors.white54,
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  ready
                      ? 'Your Star Chest is ready to claim!'
                      : '$starsNeeded more ${starsNeeded == 1 ? 'star' : 'stars'} to unlock this chest.',
                  style: TextStyle(
                    color: ready ? AppColors.green : Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          _RewardActionButton(
            text: ready ? 'CLAIM 100 COINS' : 'COLLECT MORE STARS',
            icon: ready
                ? Icons.card_giftcard_rounded
                : Icons.star_rounded,
            color: ready ? AppColors.gold : Colors.white24,
            foreground:
                ready ? RewardsScreen._background : Colors.white54,
            height: 58,
            onPressed: ready ? onClaim : null,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// REWARD ICON BOX
// --------------------------------------------------

class _RewardIconBox extends StatelessWidget {
  const _RewardIconBox({
    required this.icon,
    required this.color,
    this.size = 50,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Icon(
        icon,
        color: color,
        size: size * 0.55,
      ),
    );
  }
}

// --------------------------------------------------
// COIN REWARD BADGE
// --------------------------------------------------

class _CoinRewardBadge extends StatelessWidget {
  const _CoinRewardBadge({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.monetization_on_rounded,
            color: AppColors.gold,
            size: 17,
          ),
          const SizedBox(width: 5),
          Text(
            '+$amount',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// REWARD ACTION BUTTON
// --------------------------------------------------

class _RewardActionButton extends StatelessWidget {
  const _RewardActionButton({
    required this.text,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.height,
    required this.onPressed,
    this.loading = false,
  });

  final String text;
  final IconData icon;
  final Color color;
  final Color foreground;
  final double height;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foreground,
          disabledBackgroundColor: color,
          disabledForegroundColor: foreground.withValues(alpha: 0.65),
          elevation: onPressed == null ? 0 : 8,
          shadowColor: Colors.black.withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: loading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
