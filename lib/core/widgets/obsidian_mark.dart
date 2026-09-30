import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Obsidian brand mark — a faceted volcanic-glass gem, drawn in code so
/// it stays crisp at any size.
class ObsidianMark extends StatelessWidget {
  const ObsidianMark({super.key, this.size = 96, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GemPainter(glow: glow)),
    );
  }
}

class _GemPainter extends CustomPainter {
  _GemPainter({required this.glow});

  final bool glow;

  // One colour per facet, clockwise from the top-right. Light catches the
  // upper facets; the cyan and rose facets give the glass its iridescence.
  static const _facets = [
    Color(0xFFC9C0FF),
    Color(0xFF7FB2FF),
    Color(0xFF3A2E8C),
    Color(0xFF1E1848),
    Color(0xFFB07BE0),
    Color(0xFF8B7CF6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final vertices = List.generate(6, (i) {
      final angle = -math.pi / 2 + i * math.pi / 3;
      return center + Offset(math.cos(angle), math.sin(angle)) * radius;
    });
    // Off-centre apex makes the facets read as a cut stone, not a flat hexagon.
    final apex = center + Offset(radius * 0.08, -radius * 0.12);

    final outline = Path()..addPolygon(vertices, true);

    if (glow) {
      canvas.drawPath(
        outline,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.14),
      );
    }

    for (var i = 0; i < 6; i++) {
      final facet = Path()
        ..moveTo(apex.dx, apex.dy)
        ..lineTo(vertices[i].dx, vertices[i].dy)
        ..lineTo(vertices[(i + 1) % 6].dx, vertices[(i + 1) % 6].dy)
        ..close();
      canvas.drawPath(facet, Paint()..color = _facets[i]);
    }

    // Soft sheen across the top of the stone.
    canvas.drawPath(
      outline,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.55],
        ).createShader(Offset.zero & size),
    );

    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..strokeJoin = StrokeJoin.round;
    for (final v in vertices) {
      canvas.drawLine(apex, v, edge);
    }
    canvas.drawPath(outline, edge);
  }

  @override
  bool shouldRepaint(_GemPainter oldDelegate) => oldDelegate.glow != glow;
}
