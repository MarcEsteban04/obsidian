import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/face_unlock/data/face_crop.dart';

void main() {
  group('FrameGeometry.toRaw', () {
    // A 4×2 raw frame; rotating it 90° clockwise gives a 2×4 upright one.
    const w = 4, h = 2;

    test('swaps sides when sideways', () {
      const frame = FrameGeometry(width: w, height: h, rotation: 90);
      expect(frame.uprightWidth, h);
      expect(frame.uprightHeight, w);
    });

    for (final rotation in [0, 90, 180, 270]) {
      test('round-trips every pixel at $rotation°', () {
        final frame = FrameGeometry(width: w, height: h, rotation: rotation);
        final seen = <(double, double)>{};
        for (var y = 0; y < frame.uprightHeight; y++) {
          for (var x = 0; x < frame.uprightWidth; x++) {
            final (rx, ry) = frame.toRaw(x.toDouble(), y.toDouble());
            expect(rx, inInclusiveRange(0, w - 1));
            expect(ry, inInclusiveRange(0, h - 1));
            seen.add((rx, ry));
          }
        }
        // Every raw pixel is hit exactly once: a true rotation, no folding.
        expect(seen, hasLength(w * h));
      });
    }

    test('90° clockwise puts the raw bottom-left at the upright top-left', () {
      const frame = FrameGeometry(width: w, height: h, rotation: 90);
      expect(frame.toRaw(0, 0), (0.0, (h - 1).toDouble()));
    });
  });

  group('FaceCrop.fromNv21', () {
    /// NV21 frame whose luma is bright on the raw left half, dark on the
    /// right, with neutral chroma.
    Uint8List halfBright(int w, int h) {
      final bytes = Uint8List(w * h * 3 ~/ 2)
        ..fillRange(w * h, w * h * 3 ~/ 2, 128);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          bytes[y * w + x] = x < w ~/ 2 ? 255 : 0;
        }
      }
      return bytes;
    }

    test('returns 112×112 RGB scaled to -1..1', () {
      const frame = FrameGeometry(width: 64, height: 48, rotation: 0);
      final crop = FaceCrop.fromNv21(
        halfBright(64, 48),
        frame,
        centerX: 32,
        centerY: 24,
        side: 40,
        angle: 0,
      );
      expect(crop, hasLength(112 * 112 * 3));
      expect(crop.reduce(math.max), lessThanOrEqualTo(1));
      expect(crop.reduce(math.min), greaterThanOrEqualTo(-1));
      // Unrotated: the bright raw half stays on the crop's left.
      expect(crop[0], greaterThan(0.9)); // top-left red
      expect(crop[(112 - 1) * 3], lessThan(-0.9)); // top-right red
    });

    test('at 90° the raw left half ends up on top', () {
      const frame = FrameGeometry(width: 64, height: 48, rotation: 90);
      final crop = FaceCrop.fromNv21(
        halfBright(64, 48),
        frame,
        centerX: frame.uprightWidth / 2,
        centerY: frame.uprightHeight / 2,
        side: 40,
        angle: 0,
      );
      final topMiddle = crop[(56) * 3];
      final bottomMiddle = crop[(111 * 112 + 56) * 3];
      expect(topMiddle, greaterThan(0.9));
      expect(bottomMiddle, lessThan(-0.9));
    });
  });
}
