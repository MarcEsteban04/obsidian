import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Gently bobs [child] up and down, forever.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.distance = 6});

  final Widget child;
  final double distance;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          math.sin(_controller.value * 2 * math.pi) * widget.distance,
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}
