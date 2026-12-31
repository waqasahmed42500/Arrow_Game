import 'package:flutter/material.dart';

/// Works like [AspectRatio], but leans the board back a little, so it is seen
/// from the same angle as the vehicles. Taps still land on the right bus.
class TiltedBoard extends StatelessWidget {
  const TiltedBoard({
    super.key,
    required this.aspectRatio,
    required this.child,
  });

  final double aspectRatio;
  final Widget child;

  /// How far it leans. 0 is flat; more than .25 starts to look odd.
  static const _tilt = .24;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: aspectRatio,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0009)
            ..rotateX(-_tilt),
          // The near edge grows a little; this keeps it on the screen.
          child: Transform.scale(scale: .97, child: child),
        ),
      );
}
