import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _menu = [
    (
      'Daily challenge',
      'A fresh puzzle every day',
      Icons.calendar_month_rounded,
      AppColors.purple,
      AppRoutes.daily,
    ),
    (
      'Rewards',
      'Collect your prizes',
      Icons.card_giftcard_rounded,
      AppColors.red,
      AppRoutes.rewards,
    ),
    (
      'Themes',
      'Personalise your world',
      Icons.palette_rounded,
      AppColors.purple,
      AppRoutes.themes,
    ),
    (
      'Shop',
      'Power-ups and extras',
      Icons.shopping_bag_rounded,
      AppColors.orange,
      AppRoutes.shop,
    ),
    (
      'Settings',
      'Make it your way',
      Icons.settings_rounded,
      AppColors.blue,
      AppRoutes.settings,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    return Scaffold(
      body: Container(
        decoration: progress.background,
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(child: _HomeBackdrop()),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 36,
                      ),
                      child: Column(
                        children: [
                          _topBar(context),
                          const SizedBox(height: 24),
                          _hero(context),
                          const SizedBox(height: 22),
                          _playButton(context),
                          const SizedBox(height: 22),
                          _sectionTitle(),
                          const SizedBox(height: 12),
                          _menuGrid(context),
                          const SizedBox(height: 22),
                          Text(
                            'THINK • AIM • CLEAR',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .58),
                              fontSize: 10,
                              letterSpacing: 3,
                              fontWeight: FontWeight.w800,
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
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.gold,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'ARROW REALMS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              letterSpacing: 1.7,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        _topIcon(
          icon: Icons.settings_rounded,
          onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
        ),
      ],
    );
  }

  Widget _topIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: .13),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: .88, end: 1),
          duration: const Duration(milliseconds: 850),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFE98A),
                  AppColors.gold,
                  Color(0xFFE99A16),
                ],
              ),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: .32),
                  blurRadius: 28,
                  spreadRadius: 3,
                ),
                const BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 14,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_circle_up_rounded,
              color: Color(0xFF293875),
              size: 82,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Your next move\nchanges everything.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontSize: 29,
                height: 1.12,
                letterSpacing: -.5,
              ),
        ),
        const SizedBox(height: 9),
        Text(
          'Solve the paths. Clear the board. Master every realm.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .78),
            fontSize: 12,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _playButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.green.withValues(alpha: .32),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: GlossyButton(
        label: 'PLAY NOW',
        icon: Icons.play_arrow_rounded,
        color: AppColors.green,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.worlds),
      ),
    );
  }

  Widget _sectionTitle() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'EXPLORE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              letterSpacing: 2,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          'MORE WAYS TO PLAY',
          style: TextStyle(
            color: Colors.white.withValues(alpha: .55),
            fontSize: 9,
            letterSpacing: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _menuGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < _menu.length; i++)
              SizedBox(
                width: width,
                child: _MenuCard(
                  title: _menu[i].$1,
                  subtitle: _menu[i].$2,
                  icon: _menu[i].$3,
                  color: _menu[i].$4,
                  onTap: () => Navigator.pushNamed(
                    context,
                    _menu[i].$5,
                  ),
                  delay: i * 75,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MenuCard extends StatefulWidget {
  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.delay,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final int delay;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(widget.color, Colors.black, .36)!;
    final light = Color.lerp(widget.color, Colors.white, .22)!;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + widget.delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? .96 : 1,
          duration: const Duration(milliseconds: 110),
          child: Container(
            constraints: const BoxConstraints(minHeight: 116),
            padding: const EdgeInsets.fromLTRB(13, 14, 11, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [light, widget.color, dark],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: .32)),
              boxShadow: [
                BoxShadow(
                  color: dark.withValues(alpha: .65),
                  offset: const Offset(0, 5),
                  blurRadius: 3,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 37,
                      height: 37,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white.withValues(alpha: .8),
                      size: 17,
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .78),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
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

class _HomeBackdrop extends StatefulWidget {
  const _HomeBackdrop();

  @override
  State<_HomeBackdrop> createState() => _HomeBackdropState();
}

class _HomeBackdropState extends State<_HomeBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * math.pi * 2;
        return CustomPaint(
          painter: _HomeBackdropPainter(t),
          size: Size.infinite,
        );
      },
    );
  }
}

class _HomeBackdropPainter extends CustomPainter {
  const _HomeBackdropPainter(this.time);

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final spots = [
      Offset(size.width * .12, size.height * .2),
      Offset(size.width * .9, size.height * .36),
      Offset(size.width * .7, size.height * .82),
      Offset(size.width * .08, size.height * .72),
    ];

    for (var i = 0; i < spots.length; i++) {
      final centre = spots[i] +
          Offset(
            math.sin(time + i) * 12,
            math.cos(time * .8 + i) * 15,
          );
      final radius = 90.0 + i * 12;
      paint.shader = RadialGradient(
        colors: [
          (i.isEven ? const Color(0xFF9B7CFF) : const Color(0xFF58D7FF))
              .withValues(alpha: .12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: centre, radius: radius));
      canvas.drawCircle(centre, radius, paint);
    }

    paint.shader = null;
    for (var i = 0; i < 24; i++) {
      final x = ((i * 71.0) % 100) / 100 * size.width;
      final y = ((i * 43.0) % 100) / 100 * size.height;
      final pulse = .45 + .35 * math.sin(time + i);
      paint.color = Colors.white.withValues(alpha: .08 * pulse);
      canvas.drawCircle(Offset(x, y), 1.2 + (i % 3) * .5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeBackdropPainter oldDelegate) =>
      oldDelegate.time != time;
}