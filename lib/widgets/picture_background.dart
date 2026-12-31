import 'package:flutter/material.dart';

/// The theme's colours with a picture blended on top. If the picture is
/// missing, only the theme shows.
class PictureBackground extends StatelessWidget {
  const PictureBackground({
    super.key,
    required this.decoration,
    required this.image,
    required this.child,
    this.opacity = .7,
  });

  final double opacity;
  final Decoration decoration;
  final String image;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: decoration,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: opacity,
              child: Image.asset(
                'assets/images/$image.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            child,
          ],
        ),
      );
}

/// The logo picture, or [fallback] while there is no picture.
class GameLogo extends StatelessWidget {
  const GameLogo({super.key, required this.size, required this.fallback});

  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo.png',
        width: size,
        height: size,
        errorBuilder: (_, __, ___) => fallback,
      );
}