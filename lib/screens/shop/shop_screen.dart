
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/ads/ad_service.dart';
import '../../services/purchases/purchase_service.dart';
import '../../services/progress/progress_service.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  static const _goods = [
    (PowerUp.hint, 'Hint', Icons.lightbulb_rounded, 40, 'Get a helpful clue'),
    (PowerUp.undo, 'Undo', Icons.undo_rounded, 30, 'Reverse your last move'),
    (
      PowerUp.bomb,
      'Bomb',
      Icons.brightness_7_rounded,
      80,
      'Clear a difficult spot'
    ),
    (PowerUp.shuffle, 'Shuffle', Icons.shuffle_rounded, 60, 'Mix up the board'),
  ];

  static const _background = Color(0xFF171D32);
  static const _card = Color(0xFF252B43);

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Shop',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          _ShopBalance(coins: progress.coins),

          const SizedBox(height: 28),

          if (!progress.adsRemoved) ...[
            const _SectionTitle(
              title: 'Premium Upgrade',
              subtitle: 'A smoother experience, without interruptions.',
            ),
            const SizedBox(height: 13),

            _RemoveAdsCard(
              onBuy: () async {
                final message = await PurchaseService.instance.buy();

                if (message != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(message)),
                  );
                }
              },
              onRestore: () async {
                await PurchaseService.instance.restore();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Restore request submitted.'),
                    ),
                  );
                }
              },
            ),

            const SizedBox(height: 28),
          ],

          const _SectionTitle(
            title: 'Get Free Coins',
            subtitle: 'Watch a short video and earn 30 coins.',
          ),
          const SizedBox(height: 13),

          _WatchAdCard(
            onWatch: () async {
              final earned = await AdService.instance.showRewarded();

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
            },
          ),

          const SizedBox(height: 28),

          const _SectionTitle(
            title: 'Power-ups',
            subtitle: 'Get extra help during challenging levels.',
          ),
          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PowerUpCard(
                  item: _goods[0],
                  count: progress.count(_goods[0].$1),
                  canAfford: progress.coins >= _goods[0].$4,
                  onBuy: () => progress.buy(
                    _goods[0].$1,
                    _goods[0].$4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PowerUpCard(
                  item: _goods[1],
                  count: progress.count(_goods[1].$1),
                  canAfford: progress.coins >= _goods[1].$4,
                  onBuy: () => progress.buy(
                    _goods[1].$1,
                    _goods[1].$4,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PowerUpCard(
                  item: _goods[2],
                  count: progress.count(_goods[2].$1),
                  canAfford: progress.coins >= _goods[2].$4,
                  onBuy: () => progress.buy(
                    _goods[2].$1,
                    _goods[2].$4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PowerUpCard(
                  item: _goods[3],
                  count: progress.count(_goods[3].$1),
                  canAfford: progress.coins >= _goods[3].$4,
                  onBuy: () => progress.buy(
                    _goods[3].$1,
                    _goods[3].$4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// BALANCE
// --------------------------------------------------

class _ShopBalance extends StatelessWidget {
  const _ShopBalance({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.28),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 13,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: AppColors.gold,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR BALANCE',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Available coins',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.monetization_on_rounded,
            color: AppColors.gold,
            size: 23,
          ),
          const SizedBox(width: 6),
          Text(
            '$coins',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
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
// REMOVE ADS PREMIUM CARD
// --------------------------------------------------

class _RemoveAdsCard extends StatelessWidget {
  const _RemoveAdsCard({
    required this.onBuy,
    required this.onRestore,
  });

  final VoidCallback onBuy;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.48),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Premium heading
          Row(
            children: [
              Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.gold,
                  size: 32,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Remove Ads',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'One-time premium upgrade',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'PREMIUM',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 21),

          const _BenefitRow(
            icon: Icons.check_circle_rounded,
            text: 'No full-screen ads between levels',
          ),
          const SizedBox(height: 12),
          const _BenefitRow(
            icon: Icons.check_circle_rounded,
            text: 'Enjoy uninterrupted gameplay',
          ),

          const SizedBox(height: 21),

          // Full-width premium button for easy thumb access.
          _ShopActionButton(
            text: 'BUY PREMIUM',
            icon: Icons.shopping_cart_rounded,
            color: AppColors.gold,
            foreground: ShopScreen._background,
            height: 64,
            fontSize: 16,
            iconSize: 21,
            onPressed: onBuy,
          ),

          const SizedBox(height: 9),

          // Restore is also given a comfortable full-width touch area.
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton.icon(
              onPressed: onRestore,
              icon: const Icon(
                Icons.restore_rounded,
                size: 18,
              ),
              label: const Text(
                'Restore Purchase',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white60,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// FREE COINS CARD
// --------------------------------------------------

class _WatchAdCard extends StatelessWidget {
  const _WatchAdCard({required this.onWatch});

  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.35),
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
              _IconBox(
                icon: Icons.play_circle_fill_rounded,
                color: AppColors.green,
                size: 52,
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
                size: 25,
              ),
            ],
          ),

          const SizedBox(height: 17),

          _ShopActionButton(
            text: 'WATCH & EARN 30 COINS',
            icon: Icons.play_arrow_rounded,
            color: AppColors.green,
            foreground: Colors.white,
            height: 57,
            fontSize: 14,
            iconSize: 21,
            onPressed: onWatch,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// POWER-UP CARD
// --------------------------------------------------

class _PowerUpCard extends StatelessWidget {
  const _PowerUpCard({
    required this.item,
    required this.count,
    required this.canAfford,
    required this.onBuy,
  });

  final (PowerUp, String, IconData, int, String) item;
  final int count;
  final bool canAfford;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final color = switch (item.$1) {
      PowerUp.hint => AppColors.gold,
      PowerUp.undo => AppColors.blue,
      PowerUp.bomb => AppColors.orange,
      PowerUp.shuffle => AppColors.purple,
    };

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBox(
                icon: item.$3,
                color: color,
                size: 43,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'x$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            item.$2,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            item.$5,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 15),

          _ShopActionButton(
            text: '${item.$4} COINS',
            icon: Icons.monetization_on_rounded,
            color: color,
            foreground: Colors.white,
            height: 49,
            fontSize: 11,
            iconSize: 15,
            horizontalPadding: 5,
            onPressed: canAfford ? onBuy : null,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// SHARED ICON BOX
// --------------------------------------------------

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
    this.size = 48,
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
        borderRadius: BorderRadius.circular(14),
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
// BENEFIT ROW
// --------------------------------------------------

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppColors.green,
          size: 19,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// RAISED ACTION BUTTON
// --------------------------------------------------

class _ShopActionButton extends StatelessWidget {
  const _ShopActionButton({
    required this.text,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.height,
    required this.fontSize,
    required this.iconSize,
    required this.onPressed,
    this.horizontalPadding = 14,
  });

  final String text;
  final IconData icon;
  final Color color;
  final Color foreground;
  final double height;
  final double fontSize;
  final double iconSize;
  final double horizontalPadding;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: iconSize,
        ),
        label: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foreground,
          disabledBackgroundColor: Colors.white12,
          disabledForegroundColor: Colors.white38,
          minimumSize: Size(0, height),
          elevation: onPressed == null ? 0 : 8,
          shadowColor: Colors.black.withValues(alpha: 0.55),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 10,
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
