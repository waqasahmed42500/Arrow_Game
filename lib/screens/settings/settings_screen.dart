
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../services/progress/progress_service.dart';
import '../../widgets/buttons/glossy_button.dart';
import '../../widgets/popups/game_popup.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressService>();

    return Scaffold(
      backgroundColor: const Color(0xFF11132D),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'SETTINGS',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/settings_bg.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF25205D),
                    Color(0xFF151832),
                    Color(0xFF101326),
                  ],
                ),
              ),
            ),
          ),

          // Dark atmospheric overlay for readable UI.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xAA10132D),
                  Color(0xCC10132D),
                  Color(0xF210132D),
                ],
              ),
            ),
          ),

          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(19, 12, 19, 30),
              children: [
                const SizedBox(height: 42),

                _hero(progress),

                const SizedBox(height: 30),

                const _SectionHeading(
                  title: 'GAME EXPERIENCE',
                  subtitle: 'Personalise the way you play',
                  icon: Icons.tune_rounded,
                ),

                const SizedBox(height: 13),

                _GlassPanel(
                  child: Column(
                    children: [
                      _SettingRow(
                        icon: Icons.volume_up_rounded,
                        title: 'Sound Effects',
                        subtitle: 'Game sounds and feedback',
                        color: const Color(0xFF63B8FF),
                        enabled: progress.sound,
                        onChanged: progress.setSound,
                      ),
                      _line(),
                      _SettingRow(
                        icon: Icons.music_note_rounded,
                        title: 'Background Music',
                        subtitle: 'Music during gameplay',
                        color: const Color(0xFFBD8BFF),
                        enabled: progress.music,
                        onChanged: progress.setMusic,
                      ),
                      _line(),
                      _SettingRow(
                        icon: Icons.vibration_rounded,
                        title: 'Vibration',
                        subtitle: 'Touch and gameplay feedback',
                        color: const Color(0xFFFFC56D),
                        enabled: progress.haptics,
                        onChanged: progress.setHaptics,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const _SectionHeading(
                  title: 'YOUR GAME',
                  subtitle: 'Your journey so far',
                  icon: Icons.auto_awesome_rounded,
                ),

                const SizedBox(height: 13),

                _GlassPanel(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 17,
                    ),
                    child: Row(
                      children: [
                        _Stat(
                          icon: Icons.flag_rounded,
                          value: '${progress.unlocked}',
                          label: 'LEVEL',
                        ),
                        _verticalLine(),
                        _Stat(
                          icon: Icons.star_rounded,
                          value: '${progress.totalStars}',
                          label: 'STARS',
                        ),
                        _verticalLine(),
                        _Stat(
                          icon: Icons.monetization_on_rounded,
                          value: '${progress.coins}',
                          label: 'COINS',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                const _SectionHeading(
                  title: 'DANGER ZONE',
                  subtitle: 'Be careful with these actions',
                  icon: Icons.shield_rounded,
                ),

                const SizedBox(height: 13),

                _ResetPanel(
                  onTap: () => _confirmReset(context, progress),
                ),

                const SizedBox(height: 30),

                const Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.diamond_rounded,
                        color: Color(0xFFFFD47B),
                        size: 24,
                      ),
                      SizedBox(height: 7),
                      Text(
                        'ARROW REALMS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Your next move changes everything.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(ProgressService progress) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xDD4C3B91),
            Color(0xCC29275E),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: Colors.white.withValues(alpha: .23),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7E5DFF).withValues(alpha: .18),
            blurRadius: 25,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 57,
            height: 57,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFD98A),
                  Color(0xFFEF9E42),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: .25),
                  blurRadius: 15,
                ),
              ],
            ),
            child: const Icon(
              Icons.settings_rounded,
              color: Color(0xFF4A286B),
              size: 31,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MAKE YOURSELF AT HOME',
                  style: TextStyle(
                    color: Color(0xFFFFD98A),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Game Settings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Level ${progress.unlocked}  •  ${progress.coins} coins',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.auto_awesome,
            color: Color(0xFFFFD98A),
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _line() => Divider(
        height: 1,
        indent: 65,
        endIndent: 16,
        color: Colors.white.withValues(alpha: .09),
      );

  Widget _verticalLine() => Container(
        width: 1,
        height: 38,
        color: Colors.white.withValues(alpha: .13),
      );

  Future<void> _confirmReset(
    BuildContext context,
    ProgressService progress,
  ) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: GamePopup(
            title: 'RESET PROGRESS?',
            accent: AppColors.red,
            emblemHeight: 80,
            emblem: const PopupBadge(
              icon: Icons.delete_rounded,
              color: AppColors.red,
            ),
            children: [
              const PopupText(
                'All stars, coins and power-ups will be lost.',
              ),
              const SizedBox(height: 16),
              GlossyButton(
                label: 'Cancel',
                icon: Icons.close_rounded,
                color: AppColors.green,
                onPressed: () => Navigator.pop(dialog, false),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text(
                  'Reset',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (sure == true) {
      progress.reset();
    }
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xB91A2044),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: Colors.white.withValues(alpha: .17),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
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
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .11),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: .14),
            ),
          ),
          child: Icon(icon, color: const Color(0xFFFFD58A), size: 19),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!enabled),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: color.withValues(alpha: .22),
                ),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: enabled,
              onChanged: onChanged,
              activeTrackColor: const Color(0xFF72D69A),
              activeThumbColor: Colors.white,
              inactiveTrackColor: Colors.white24,
              inactiveThumbColor: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFFFD47B), size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetPanel extends StatelessWidget {
  const _ResetPanel({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xAA5B263F),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: const Color(0xFFFF8585).withValues(alpha: .35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: Color(0xFFFF8585),
                  size: 24,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reset Game Progress',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Permanently clear your saved progress',
                      style: TextStyle(
                        color: Color(0xFFFFB6B6),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFFFF8585),
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
