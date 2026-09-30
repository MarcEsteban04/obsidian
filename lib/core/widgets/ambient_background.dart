import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Deep background with soft iridescent light pooling from the edges.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Glow(
            alignment: const Alignment(-0.9, -0.85),
            color: AppColors.accent.withValues(alpha: 0.22),
          ),
          _Glow(
            alignment: const Alignment(1.1, -0.3),
            color: AppColors.links.withValues(alpha: 0.09),
          ),
          _Glow(
            alignment: const Alignment(0.2, 1.2),
            color: AppColors.memories.withValues(alpha: 0.08),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.alignment, required this.color});

  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: alignment,
            radius: 0.9,
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
