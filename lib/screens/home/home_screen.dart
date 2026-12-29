import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/picture_background.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    return Scaffold(
      body: PictureBackground(
        decoration: progress.background,
        image: 'bg_home',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: math.max(0, box.maxHeight - 36)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _topBar(context),
                    const SizedBox(height: 20),
                    const _Enter(delay: 0, child: _Hero()),
                    const SizedBox(height: 24),
                    _Enter(delay: 150, child: _playButton(context)),
                    const SizedBox(height: 26),
                    _Enter(delay: 300, child: _menu(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.auto_awesome_rounded, color: AppColors.gold),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'ARROW REALMS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              letterSpacing: 2,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Settings',
          style: IconButton.styleFrom(backgroundColor: Colors.white24),
          icon: const Icon(Icons.settings_rounded, color: Colors.white),
          onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
        ),
      ],
    );
  }

  Widget _playButton(BuildContext context) {
    return _Loop(
      builder: (t, child) => Transform.scale(
        scale: 1 + .025 * math.sin(t * math.pi * 4).abs(),
        child: child,
      ),
      child: SizedBox(
        width: double.infinity,
        child: GlossyButton(
          label: 'PLAY NOW',
          icon: Icons.play_arrow_rounded,
          color: AppColors.green,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.worlds),
        ),
      ),
    );
  }

  Widget _menu(BuildContext context) {
    Widget card(String title, IconData icon, Color color, String route) {
      return Expanded(
        child: _MenuCard(
          title: title,
          icon: icon,
          color: color,
          onTap: () => Navigator.pushNamed(context, route),
        ),
      );
    }

    return Column(
      children: [
        Row(children: [
          card('Daily challenge', Icons.calendar_month_rounded,
              AppColors.purple, AppRoutes.daily),
          const SizedBox(width: 14),
          card('Rewards', Icons.card_giftcard_rounded, AppColors.red,
              AppRoutes.rewards),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          card('Themes', Icons.palette_rounded, AppColors.blue,
              AppRoutes.themes),
          const SizedBox(width: 14),
          card('Shop', Icons.shopping_bag_rounded, AppColors.orange,
              AppRoutes.shop),
        ]),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Loop(
          builder: (t, child) => Transform.translate(
            offset: Offset(0, math.sin(t * math.pi * 2) * 8),
            child: child,
          ),
          child: GameLogo(size: 132, fallback: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFFFE98A), AppColors.gold, Color(0xFFE99A16)],
              ),
              border: Border.all(color: Colors.white, width: 5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: .5),
                  blurRadius: 36,
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_upward_rounded,
              color: Color(0xFF293875),
              size: 84,
            ),
          )),
        ),
        const SizedBox(height: 22),
        Text(
          'Your next move\nchanges everything.',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .displaySmall
              ?.copyWith(fontSize: 29, height: 1.15),
        ),
      ],
    );
  }
}

/// Dabne wala 3D card.
class _MenuCard extends StatefulWidget {
  const _MenuCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(widget.color, Colors.black, .36)!;
    final light = Color.lerp(widget.color, Colors.white, .22)!;

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _down ? 5 : 0, 0),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [light, widget.color],
          ),
          border: Border.all(color: Colors.white38),
          boxShadow: [
            BoxShadow(color: dark, offset: Offset(0, _down ? 1 : 6)),
          ],
        ),
        child: Column(
          children: [
            Icon(widget.icon, color: Colors.white, size: 36),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lagatar chalne wali animation.
class _Loop extends StatefulWidget {
  const _Loop({required this.builder, required this.child});

  final Widget Function(double t, Widget child) builder;
  final Widget child;

  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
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
      child: widget.child,
      builder: (context, child) => widget.builder(_controller.value, child!),
    );
  }
}

/// Screen khulte waqt neeche se upar aane wali animation.
class _Enter extends StatelessWidget {
  const _Enter({required this.delay, required this.child});

  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 500 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 30 * (1 - v)), child: child),
      ),
    );
  }
}
