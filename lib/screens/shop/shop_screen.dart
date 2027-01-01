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
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${progress.coins}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          _ShopBalance(coins: progress.coins),
          const SizedBox(height: 24),
          if (!progress.adsRemoved) ...[
            const _SectionTitle(
              title: 'Premium Upgrade',
              subtitle: 'Enjoy a cleaner gaming experience.',
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 25),
          ],
          const _SectionTitle(
            title: 'Get Free Coins',
            subtitle: 'Watch a short ad and earn coins.',
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 25),
          const _SectionTitle(
            title: 'Power-ups',
            subtitle: 'Get extra help during challenging levels.',
          ),
          const SizedBox(height: 14),
          Row(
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

class _ShopBalance extends StatelessWidget {
  const _ShopBalance({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_rounded,
            color: AppColors.gold,
            size: 30,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Your Balance',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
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
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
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
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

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
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.55),
          width: 1.3,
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
              _IconBox(
                icon: Icons.workspace_premium_rounded,
                color: AppColors.gold,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Remove Ads',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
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
            ],
          ),
          const SizedBox(height: 16),
          const _BenefitRow(
            icon: Icons.check_circle_rounded,
            text: 'No full-screen ads between levels',
          ),
          const SizedBox(height: 9),
          const _BenefitRow(
            icon: Icons.check_circle_rounded,
            text: 'Enjoy uninterrupted gameplay',
          ),
          const SizedBox(height: 17),
          _RaisedButton(
            text: 'BUY PREMIUM',
            icon: Icons.shopping_cart_rounded,
            color: AppColors.gold,
            foreground: ShopScreen._background,
            onPressed: onBuy,
          ),
          const SizedBox(height: 5),
          Center(
            child: TextButton(
              onPressed: onRestore,
              child: const Text(
                'Restore Purchase',
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchAdCard extends StatelessWidget {
  const _WatchAdCard({required this.onWatch});

  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          _IconBox(
            icon: Icons.play_circle_fill_rounded,
            color: AppColors.green,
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
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Watch a rewarded video',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 105,
            child: _RaisedButton(
              text: 'WATCH',
              icon: Icons.play_arrow_rounded,
              color: AppColors.green,
              foreground: Colors.white,
              onPressed: onWatch,
            ),
          ),
        ],
      ),
    );
  }
}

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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ShopScreen._card,
        borderRadius: BorderRadius.circular(17),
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
                  horizontal: 9,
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
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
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
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 11,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: _RaisedButton(
              text: '${item.$4} COINS',
              icon: Icons.monetization_on_rounded,
              color: color,
              foreground: Colors.white,
              onPressed: canAfford ? onBuy : null,
            ),
          ),
        ],
      ),
    );
  }
}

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
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Icon(
        icon,
        color: color,
        size: size * 0.56,
      ),
    );
  }
}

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
        Icon(icon, color: AppColors.green, size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _RaisedButton extends StatelessWidget {
  const _RaisedButton({
    required this.text,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final String text;
  final IconData icon;
  final Color color;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        text,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w900,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: foreground,
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white38,
        minimumSize: const Size(220, 64),
        elevation: 9,
        shadowColor: Colors.black.withValues(alpha: 0.55),
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    );
  }
}
