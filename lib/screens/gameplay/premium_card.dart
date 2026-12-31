import 'package:flutter/material.dart';

import '../../widgets/popups/game_popup.dart';

/// The popup for "no moves left" and, in the compact size, "parking full".
/// The compact one shows parked buses and does not dim the board.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.accent,
    this.actions = const [],
    this.onClose,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accent;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final bool compact;

  Widget _buses() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Image.asset('assets/images/bus_up.png',
                height: 74,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.directions_bus_rounded,
                    size: 56,
                    color: Colors.white)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final popup = GamePopup(
      title: title,
      accent: accent,
      onClose: onClose,
      emblemHeight: compact ? 74 : 92,
      emblem: compact ? _buses() : PopupBadge(icon: icon, color: accent),
      children: [
        PopupText(message),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: actions,
          ),
        ],
      ],
    );
    return FittedBox(fit: BoxFit.scaleDown, child: popup);
  }
}
