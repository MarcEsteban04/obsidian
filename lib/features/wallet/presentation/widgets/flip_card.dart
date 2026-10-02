import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Turns over like a real card between [front] and [back].
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.showBack,
  });

  final Widget front;
  final Widget? back;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final back = this.back;
    if (back == null) return front;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: showBack ? math.pi : 0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      builder: (context, angle, _) {
        final backVisible = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: backVisible
              // Turned the right way round again, so it doesn't read mirrored.
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi),
                  child: back,
                )
              : front,
        );
      },
    );
  }
}
