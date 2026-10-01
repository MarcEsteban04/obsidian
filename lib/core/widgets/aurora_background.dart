import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A living backdrop: pools of violet light drifting slowly across the dark.
/// Holds still when the system asks for reduced motion.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: CustomPaint(
        painter: _AuroraPainter(_controller),
        child: widget.child,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  // Each blob orbits its anchor (x, y) by (dx, dy), as fractions of the size.
  static const _blobs = [
    (
      color: AppColors.accentDeep,
      alpha: 0.34,
      x: 0.2,
      y: 0.2,
      dx: 0.14,
      dy: 0.08,
      radius: 0.9,
      phase: 0.0,
    ),
    (
      color: AppColors.magenta,
      alpha: 0.16,
      x: 0.92,
      y: 0.4,
      dx: 0.1,
      dy: 0.12,
      radius: 0.75,
      phase: 2.1,
    ),
    (
      color: Color(0xFF3D5AFE),
      alpha: 0.13,
      x: 0.4,
      y: 0.98,
      dx: 0.22,
      dy: 0.05,
      radius: 0.95,
      phase: 4.2,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 2 * math.pi;
    final bounds = Offset.zero & size;

    for (final b in _blobs) {
      final center = Offset(
        (b.x + math.sin(t + b.phase) * b.dx) * size.width,
        (b.y + math.cos(t + b.phase) * b.dy) * size.height,
      );
      final radius = b.radius * size.width;
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            colors: [
              b.color.withValues(alpha: b.alpha),
              b.color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) => false;
}
