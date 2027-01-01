import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/picture_background.dart';

class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key});

  /// Same puzzle for the whole day, between levels 30 and 89.
  static int get level =>
      30 + DateTime.now().difference(DateTime(2026)).inDays.abs() % 60;

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final done = progress.dailyDone;
    final now = DateTime.now();
    final compact = MediaQuery.sizeOf(context).height < 700;

    return Scaffold(
      body: PictureBackground(
        decoration: progress.background,
        image: 'bg_home',
        opacity: 0.55,
        child: ColoredBox(
          color: const Color(0x700D142B),
          child: SafeArea(
            child: Column(
              children: [
                _DailyHeader(coins: progress.coins),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final artHeight = compact ? 155.0 : 205.0;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 24,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Existing game artwork from the home screen.
                              Image.asset(
                                'assets/images/home_daily.png',
                                height: artHeight,
                                fit: BoxFit.contain,
                                cacheWidth: 650,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.calendar_month_rounded,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  size: artHeight * 0.75,
                                ),
                              ),

                              const SizedBox(height: 15),

                              Text(
                                'DAILY PUZZLE  ·  ${now.day} ${_months[now.month - 1]}',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),

                              const SizedBox(height: 10),

                              const Text(
                                'Daily Challenge',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.6,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black45,
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                done
                                    ? 'You completed today’s puzzle. Well played!'
                                    : 'A fresh puzzle is waiting. Can you clear it?',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),

                              const SizedBox(height: 24),

                              // One simple reward strip, not another large card.
                              _RewardStrip(done: done),

                              const SizedBox(height: 21),

                              if (!done)
                                SizedBox(
                                  width: double.infinity,
                                  height: 60,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pushNamed(
                                        context,
                                        AppRoutes.gameplay,
                                        arguments: 'daily',
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 25,
                                    ),
                                    label: const Text(
                                      'PLAY CHALLENGE',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.purple,
                                      foregroundColor: Colors.white,
                                      elevation: 8,
                                      shadowColor:
                                          Colors.black.withValues(alpha: 0.5),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const _CompletedStatus(),

                              const SizedBox(height: 17),

                              Text(
                                'PUZZLE LEVEL $level',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// HEADER
// --------------------------------------------------

class _DailyHeader extends StatelessWidget {
  const _DailyHeader({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 18, 5),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: 'Back',
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const Expanded(
            child: Text(
              'DAILY CHALLENGE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: AppColors.gold,
                  size: 19,
                ),
                const SizedBox(width: 5),
                Text(
                  '$coins',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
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
// REWARD STRIP
// --------------------------------------------------

class _RewardStrip extends StatelessWidget {
  const _RewardStrip({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: const Color(0xCC202945),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.38),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.monetization_on_rounded,
            color: AppColors.gold,
            size: 30,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TODAY’S REWARD',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '50 Coins',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          if (done)
            const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.green,
                  size: 18,
                ),
                SizedBox(width: 5),
                Text(
                  'EARNED',
                  style: TextStyle(
                    color: AppColors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            )
          else
            const Text(
              'ON WIN',
              style: TextStyle(
                color: AppColors.gold,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// COMPLETED STATUS
// --------------------------------------------------

class _CompletedStatus extends StatelessWidget {
  const _CompletedStatus();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 17),
      decoration: BoxDecoration(
        color: AppColors.green.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.45),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.green,
            size: 21,
          ),
          SizedBox(width: 9),
          Text(
            'COMPLETED FOR TODAY',
            style: TextStyle(
              color: AppColors.green,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
