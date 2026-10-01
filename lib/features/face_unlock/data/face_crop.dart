import 'dart:math' as math;
import 'dart:typed_data';

/// A camera frame's raw size and how far it must turn clockwise (0, 90,
/// 180 or 270 degrees) to be upright, as the face detector sees it.
class FrameGeometry {
  const FrameGeometry({
    required this.width,
    required this.height,
    required this.rotation,
  });

  /// Raw sensor-frame size.
  final int width;
  final int height;
  final int rotation;

  bool get _sideways => rotation == 90 || rotation == 270;
  int get uprightWidth => _sideways ? height : width;
  int get uprightHeight => _sideways ? width : height;

  /// Where upright point ([x], [y]) lies in the raw frame.
  (double, double) toRaw(double x, double y) => switch (rotation) {
    90 => (y, height - 1 - x),
    180 => (width - 1 - x, height - 1 - y),
    270 => (width - 1 - y, x),
    _ => (x, y),
  };
}

/// Cuts the face out of an NV21 camera frame as the 112×112 RGB input the
/// face model expects, levelled so the eyes sit on a horizontal line.
abstract final class FaceCrop {
  static const size = 112;

  /// [centerX], [centerY], [side] and [angle] (radians, the eye line's
  /// tilt) are in upright-frame coordinates, as the detector reports them.
  /// Pixels are scaled to -1..1, channel order R, G, B.
  static Float32List fromNv21(
    Uint8List nv21,
    FrameGeometry frame, {
    required double centerX,
    required double centerY,
    required double side,
    required double angle,
  }) {
    final out = Float32List(size * size * 3);
    final w = frame.width;
    final h = frame.height;
    final uvStart = w * h;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);

    var o = 0;
    for (var i = 0; i < size; i++) {
      final dy = ((i + 0.5) / size - 0.5) * side;
      for (var j = 0; j < size; j++) {
        final dx = ((j + 0.5) / size - 0.5) * side;
        // Turn the sampling grid with the eye line, so a tilted head comes
        // out level.
        final ux = centerX + dx * cosA - dy * sinA;
        final uy = centerY + dx * sinA + dy * cosA;
        final (rx, ry) = frame.toRaw(ux, uy);
        final x = rx.round().clamp(0, w - 1);
        final y = ry.round().clamp(0, h - 1);

        final luma = nv21[y * w + x];
        // NV21: one interleaved V,U pair per 2×2 block after the Y plane.
        final uv = uvStart + (y >> 1) * w + (x & ~1);
        final v = nv21[uv] - 128;
        final u = nv21[uv + 1] - 128;

        out[o++] = _scale(luma + 1.402 * v);
        out[o++] = _scale(luma - 0.344 * u - 0.714 * v);
        out[o++] = _scale(luma + 1.772 * u);
      }
    }
    return out;
  }

  static double _scale(double channel) => (channel.clamp(0, 255) - 128) / 128;
}
