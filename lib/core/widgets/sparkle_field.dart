import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Four-pointed sparkle centred on [center] with arm length [radius].
Path sparklePath(Offset center, double radius) {
  final c = center;
  return Path()
    ..moveTo(c.dx, c.dy - radius)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + radius, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + radius)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - radius, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - radius)
    ..close();
}

/// Scattered sparkles that twinkle in and out at their own rhythm.
class SparkleField extends StatefulWidget {
  const SparkleField({
    super.key,
    this.count = 20,
    this.color = AppColors.accentBright,
    this.seed = 7,
  });

  final int count;
  final Color color;
  final int seed;

  @override
  State<SparkleField> createState() => _SparkleFieldState();
}

class _SparkleFieldState extends State<SparkleField>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  late final List<_Sparkle> _sparkles = () {
    final random = math.Random(widget.seed);
    return List.generate(
      widget.count,
      (_) => _Sparkle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: 1.5 + random.nextDouble() * 3.5,
        phase: random.nextDouble(),
        // Whole cycles per loop keep the animation seamless.
        speed: 1 + random.nextInt(2),
      ),
    );
  }();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0.25;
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
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SparklePainter(_controller, _sparkles, widget.color),
      ),
    );
  }
}

class _Sparkle {
  const _Sparkle({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.speed,
  });

  final double x;
  final double y;
  final double size;
  final double phase;
  final int speed;
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.animation, this.sparkles, this.color)
    : super(repaint: animation);

  final Animation<double> animation;
  final List<_Sparkle> sparkles;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    for (final s in sparkles) {
      final wave = (math.sin(2 * math.pi * (t * s.speed + s.phase)) + 1) / 2;
      final opacity = wave * wave;
      if (opacity < 0.02) continue;

      final center = Offset(s.x * size.width, s.y * size.height);
      final radius = s.size * (0.6 + 0.4 * wave);
      canvas
        ..drawCircle(
          center,
          radius * 1.6,
          Paint()
            ..color = color.withValues(alpha: opacity * 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius),
        )
        ..drawPath(
          sparklePath(center, radius),
          Paint()..color = color.withValues(alpha: opacity),
        );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => false;
}
