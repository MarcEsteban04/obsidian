import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

enum FaceScanTone { scanning, success, failure }

/// The camera in a circle with a ring around it: a sweeping arc while
/// scanning, filled to [progress] when given, green on success.
class FaceScanFrame extends StatefulWidget {
  const FaceScanFrame({
    super.key,
    required this.camera,
    this.progress,
    this.tone = FaceScanTone.scanning,
    this.size = 264,
  });

  final CameraController? camera;

  /// 0..1 to fill the ring (enrollment); null to sweep (scanning).
  final double? progress;
  final FaceScanTone tone;
  final double size;

  @override
  State<FaceScanFrame> createState() => _FaceScanFrameState();
}

class _FaceScanFrameState extends State<FaceScanFrame>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final camera = widget.camera;
    final ready = camera != null && camera.value.isInitialized;
    const ring = 14.0;
    final color = switch (widget.tone) {
      FaceScanTone.success => AppColors.success,
      FaceScanTone.failure => AppColors.danger,
      FaceScanTone.scanning => AppColors.ink,
    };

    return SizedBox.square(
      dimension: size + ring * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _sweep,
            builder: (context, _) => CustomPaint(
              size: Size.square(size + ring * 2),
              painter: _RingPainter(
                progress: widget.tone == FaceScanTone.scanning
                    ? widget.progress
                    : 1,
                sweep: _sweep.value,
                color: color,
              ),
            ),
          ),
          ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: ready
                  ? FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        // The preview size is landscape; the circle is
                        // portrait, so swap the sides.
                        width: camera.value.previewSize!.height,
                        height: camera.value.previewSize!.width,
                        child: CameraPreview(camera),
                      ),
                    )
                  : const ColoredBox(
                      color: AppColors.surface,
                      child: Center(
                        child: Icon(
                          Icons.face_unlock_rounded,
                          size: 64,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
            ),
          ),
          AnimatedScale(
            scale: widget.tone == FaceScanTone.success ? 1 : 0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 44,
                color: AppColors.onInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.sweep,
    required this.color,
  });

  final double? progress;
  final double sweep;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke);
    final track = Paint()
      ..color = AppColors.surfaceHighlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    final p = progress;
    if (p == null) {
      canvas.drawArc(
        rect,
        sweep * math.pi * 2 - math.pi / 2,
        math.pi * 0.6,
        false,
        arc,
      );
    } else if (p > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * p, false, arc);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.sweep != sweep || old.color != color;
}
