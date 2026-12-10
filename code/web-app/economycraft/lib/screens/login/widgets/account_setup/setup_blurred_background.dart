import 'dart:ui';

import 'package:flutter/material.dart';

/// Full-screen, slightly blurred image used behind the account setup pages.
class SetupBlurredBackground extends StatelessWidget {
  final String imagePath;
  final double blurSigma;

  const SetupBlurredBackground({
    super.key,
    required this.imagePath,
    this.blurSigma = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Scaled up slightly so the blurred edges stay off screen.
        Transform.scale(
          scale: 1.06,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Image.asset(imagePath, fit: BoxFit.cover),
          ),
        ),
        // Light scrim so foreground cards stay readable over busy art.
        const ColoredBox(color: Color.fromARGB(70, 0, 0, 0)),
      ],
    );
  }
}
