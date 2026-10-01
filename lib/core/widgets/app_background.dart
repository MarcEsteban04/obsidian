import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// White paper with a faint dot grid fading out from the top, the quiet
/// texture behind every screen.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: CustomPaint(painter: const _DotGridPainter(), child: child),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  static const _spacing = 22.0;
  static const _radius = 1.0;

  /// Fraction of the height the grid covers before fully fading out.
  static const _reach = 0.42;

  @override
  void paint(Canvas canvas, Size size) {
    final fadeEnd = size.height * _reach;
    final paint = Paint();
    for (var y = _spacing / 2; y < fadeEnd; y += _spacing) {
      final fade = 1 - y / fadeEnd;
      paint.color = AppColors.ink.withValues(alpha: 0.09 * fade * fade);
      for (var x = _spacing / 2; x < size.width; x += _spacing) {
        canvas.drawCircle(Offset(x, y), _radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => false;
}
