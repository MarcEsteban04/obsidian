import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/capsule.dart';

/// A capsule's face: a lock (sealed), a sparkle (ready) or an open
/// envelope (opened), inside a ring that fills as the wait passes.
/// Ready capsules pulse with a ripple, inviting a tap.
class CapsuleOrb extends StatefulWidget {
  const CapsuleOrb({
    super.key,
    required this.state,
    required this.progress,
    this.size = 56,
  });

  final CapsuleState state;

  /// Share of the wait behind us, 0..1.
  final double progress;
  final double size;

  @override
  State<CapsuleOrb> createState() => _CapsuleOrbState();
}

class _CapsuleOrbState extends State<CapsuleOrb>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(CapsuleOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final animate =
        widget.state == CapsuleState.ready &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!animate) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final (icon, fill, glyph) = switch (widget.state) {
      CapsuleState.sealed => (
        Icons.lock_rounded,
        AppColors.surface,
        AppColors.ink,
      ),
      CapsuleState.ready => (
        Icons.auto_awesome_rounded,
        AppColors.ink,
        AppColors.onInk,
      ),
      CapsuleState.opened => (
        Icons.drafts_outlined,
        AppColors.surface,
        AppColors.textSecondary,
      ),
    };
    final stroke = math.max(2.5, size * 0.045);

    return SizedBox.square(
      dimension: size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => CustomPaint(
          painter: _OrbPainter(
            progress: widget.state == CapsuleState.sealed ? widget.progress : 1,
            stroke: stroke,
            pulse: widget.state == CapsuleState.ready ? _pulse.value : null,
            dim: widget.state == CapsuleState.opened,
          ),
          child: child,
        ),
        child: Padding(
          padding: EdgeInsets.all(stroke * 2.6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
            child: Icon(icon, size: size * 0.36, color: glyph),
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required this.progress,
    required this.stroke,
    required this.pulse,
    required this.dim,
  });

  final double progress;
  final double stroke;

  /// 0..1 through a ripple, when ready.
  final double? pulse;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.surfaceHighlight;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = dim ? AppColors.textMuted : AppColors.ink;

    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (progress > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, arc);
    }

    // A ring easing outward and fading, like something about to open.
    final p = pulse;
    if (p != null) {
      final inner = rect.deflate(stroke * 2.6);
      final grow = inner.inflate(stroke * 2.4 * p);
      canvas.drawOval(
        grow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.ink.withValues(alpha: 0.4 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.progress != progress || old.pulse != pulse || old.dim != dim;
}
