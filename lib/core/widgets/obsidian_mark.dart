import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Obsidian brand mark — a faceted gem cut from black glass, drawn in
/// code so it stays crisp at any size.
class ObsidianMark extends StatelessWidget {
  const ObsidianMark({super.key, this.size = 96, this.light = false});

  final double size;

  /// Pale facets, for use on ink surfaces.
  final bool light;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GemPainter(light: light)),
    );
  }
}

class _GemPainter extends CustomPainter {
  _GemPainter({required this.light});

  final bool light;

  // One tone per facet, clockwise from the top-right: light catches the
  // upper facets and falls away into black below.
  static const _dark = [
    Color(0xFF6E6E6E),
    Color(0xFF3D3D3D),
    Color(0xFF141414),
    Color(0xFF000000),
    Color(0xFF242424),
    Color(0xFF4F4F4F),
  ];
  static const _light = [
    Color(0xFFFFFFFF),
    Color(0xFFDADADA),
    Color(0xFFA8A8A8),
    Color(0xFF8A8A8A),
    Color(0xFFBFBFBF),
    Color(0xFFEDEDED),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;
    final vertices = List.generate(6, (i) {
      final angle = -math.pi / 2 + i * math.pi / 3;
      return center + Offset(math.cos(angle), math.sin(angle)) * radius;
    });
    // Off-centre apex makes the facets read as a cut stone, not a hexagon.
    final apex = center + Offset(radius * 0.08, -radius * 0.12);
    final tones = light ? _light : _dark;

    for (var i = 0; i < 6; i++) {
      final facet = Path()
        ..moveTo(apex.dx, apex.dy)
        ..lineTo(vertices[i].dx, vertices[i].dy)
        ..lineTo(vertices[(i + 1) % 6].dx, vertices[(i + 1) % 6].dy)
        ..close();
      canvas.drawPath(facet, Paint()..color = tones[i]);
    }

    final edge = Paint()
      ..color = (light ? AppColors.ink : Colors.white).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.014
      ..strokeJoin = StrokeJoin.round;
    for (final v in vertices) {
      canvas.drawLine(apex, v, edge);
    }
  }

  @override
  bool shouldRepaint(_GemPainter oldDelegate) => oldDelegate.light != light;
}
