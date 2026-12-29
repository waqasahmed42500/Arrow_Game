import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/audio/audio_service.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';

class World {
  const World(this.name, this.icon, this.colors);
  final String name;
  final IconData icon;
  final List<Color> colors;

  static const levelCount = 40;
  static const all = [
    World(
        'Fantasy Valley', Icons.castle, [Color(0xFF6FD34A), Color(0xFF1F8F5F)]),
    World('Desert Kingdom', Icons.wb_sunny,
        [Color(0xFFFFB347), Color(0xFFC4621A)]),
    World('Frozen Mountains', Icons.ac_unit,
        [Color(0xFF8FD8FF), Color(0xFF3567C9)]),
  ];
}

class WorldScreen extends StatefulWidget {
  const WorldScreen({super.key});

  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen>
    with TickerProviderStateMixin {
  static const _infoHeight = 220.0;
  static const _art = ['world_fantasy', 'world_desert', 'world_frozen'];

  /// Locked worlds whose level map can be looked at in debug builds. Levels
  /// stay locked and saved progress is not touched.
  static const _previews = {1, 2};

  late final _float =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));
  late final _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  late int _page =
      ((context.read<ProgressService>().unlocked - 1) ~/ World.levelCount)
          .clamp(0, World.all.length - 1);
  late final _pages = PageController(initialPage: _page);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _shake.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();
    final color = World.all[_page].colors.last;
    final deep = Color.lerp(color, Colors.black, .7)!;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/bg_worlds.png', fit: BoxFit.cover),
          // Darkens toward the bottom so the text reads on any picture.
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .45, .72, 1],
                colors: [
                  color.withValues(alpha: .1),
                  color.withValues(alpha: .1),
                  deep.withValues(alpha: .88),
                  deep,
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _header(context, progress),
                Expanded(
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _pages,
                        itemCount: World.all.length,
                        onPageChanged: (p) => setState(() => _page = p),
                        itemBuilder: (context, i) =>
                            _world(context, progress, i),
                      ),
                      _arrow(-1),
                      _arrow(1),
                    ],
                  ),
                ),
                _dots(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, ProgressService progress) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
        child: Row(
          children: [
            IconButton.filled(
              tooltip: 'Back',
              style: IconButton.styleFrom(backgroundColor: AppColors.blue),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Choose a world',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            const Icon(Icons.monetization_on, color: AppColors.gold),
            const SizedBox(width: 4),
            Text('${progress.coins}',
                style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      );

  Widget _world(BuildContext context, ProgressService progress, int i) {
    final world = World.all[i];
    final text = Theme.of(context).textTheme;
    final first = i * World.levelCount + 1;
    final last = first + World.levelCount - 1;
    final open = progress.unlocked >= first;
    final done = (progress.unlocked - first).clamp(0, World.levelCount);
    var stars = 0;
    for (var n = first; n <= last; n++) {
      stars += progress.starsFor(n);
    }

    Widget island = Image.asset('assets/images/${_art[i]}.png',
        fit: BoxFit.contain, cacheWidth: 900);
    if (!open) {
      // Greyed, dimmed and softly blurred until the world is earned.
      island = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          .46, .36, .04, 0, -12, //
          .11, .71, .04, 0, -12, //
          .11, .36, .39, 0, -4, //
          0, 0, 0, 1, 0,
        ]),
        child: island,
      );
      island = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
        child: island,
      );
    }

    const shadow = [Shadow(color: Colors.black54, blurRadius: 8)];
    final body = text.bodyLarge?.copyWith(fontSize: 18, shadows: shadow);

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _float,
                // The picture has empty edges, so it is scaled past them.
                child: Transform.scale(scale: 1.28, child: island),
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                      0, Curves.easeInOut.transform(_float.value) * 16 - 8),
                  child: child,
                ),
              ),
              if (!open)
                Align(
                  alignment: const Alignment(0, .20),
                  child: GestureDetector(
                    onTap: () {
                      AudioService.instance.play(Sfx.error);
                      _shake.forward(from: 0);
                    },
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_float, _shake]),
                      child: Image.asset('assets/images/lock.png',
                          width: 135, cacheWidth: 336, semanticLabel: 'Locked'),
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0,
                            Curves.easeInOut.transform(_float.value) * 16 - 8),
                        child: Container(
                          width: 180,
                          height: 180,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(colors: [
                              AppColors.gold
                                  .withValues(alpha: .3 + .25 * _float.value),
                              AppColors.gold.withValues(alpha: 0),
                            ]),
                          ),
                          child: Transform.rotate(
                            angle: sin(_shake.value * pi * 6) *
                                .2 *
                                (1 - _shake.value),
                            alignment: Alignment.topCenter,
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: _infoHeight,
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                      child: Text(world.name,
                          style: text.displaySmall?.copyWith(fontSize: 38))),
                  Text('Levels $first to $last', style: body),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$done of ${World.levelCount} cleared', style: body),
                      const SizedBox(width: 20),
                      const Icon(Icons.star_rounded, color: AppColors.gold),
                      Text(' $stars/${World.levelCount * 3}', style: body),
                    ],
                  ),
                  if (!open && kDebugMode && _previews.contains(i))
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.levels,
                          arguments: i),
                      icon: const Icon(Icons.visibility_rounded,
                          color: Colors.white),
                      label: Text('Preview levels', style: body),
                    )
                  else
                    const SizedBox(height: 20),
                  SizedBox(
                    height: 64,
                    width: 280,
                    child: open
                        ? GlossyButton(
                            label: 'Play now',
                            icon: Icons.play_arrow_rounded,
                            color: AppColors.green,
                            onPressed: () => Navigator.pushNamed(
                                context, AppRoutes.levels,
                                arguments: i),
                          )
                        : Center(
                            child: Text('Clear level ${first - 1} to unlock',
                                style: text.titleLarge?.copyWith(
                                    color: AppColors.gold, shadows: shadow)),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Sits beside the picture, and is hidden at the first and last world.
  Widget _arrow(int step) {
    final target = _page + step;
    if (target < 0 || target >= World.all.length) {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: 0,
      bottom: _infoHeight,
      left: step < 0 ? 4 : null,
      right: step > 0 ? 4 : null,
      child: Center(
        child: IconButton(
          tooltip: step < 0 ? 'Previous world' : 'Next world',
          onPressed: () {
            AudioService.instance.play(Sfx.tap);
            _go(target);
          },
          icon: Icon(
            step < 0
                ? Icons.arrow_back_ios_new_rounded
                : Icons.arrow_forward_ios_rounded,
            size: 36,
            color: Colors.white,
            shadows: const [Shadow(color: Colors.black87, blurRadius: 10)],
          ),
        ),
      ),
    );
  }

  Widget _dots() => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < World.all.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _page ? 28 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.gold : Colors.white54,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
          ],
        ),
      );
}