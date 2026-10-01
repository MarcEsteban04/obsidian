import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/face_unlock/domain/face_template.dart';

/// A random 192-d direction, and noisy copies of it.
List<double> _vector(math.Random r) =>
    List.generate(192, (_) => r.nextDouble() * 2 - 1);

List<double> _near(List<double> base, math.Random r, double noise) => [
  for (final x in base) x + (r.nextDouble() * 2 - 1) * noise,
];

void main() {
  final random = math.Random(7);
  final me = _vector(random);
  final enrolled = FaceTemplate.fromSamples([
    for (var i = 0; i < 6; i++) _near(me, random, 0.25),
  ]);

  test('stores unit-length samples', () {
    for (final s in enrolled.samples) {
      final length = math.sqrt(s.fold(0.0, (sum, x) => sum + x * x));
      expect(length, closeTo(1, 1e-9));
    }
  });

  test('keeps the threshold within its safe range', () {
    expect(
      enrolled.threshold,
      inInclusiveRange(FaceTemplate.minThreshold, FaceTemplate.maxThreshold),
    );
  });

  test('accepts a new look at the same face', () {
    expect(enrolled.matches(_near(me, random, 0.25)), isTrue);
  });

  test('rejects someone else', () {
    for (var i = 0; i < 20; i++) {
      expect(enrolled.matches(_vector(random)), isFalse);
    }
  });

  test('survives a JSON round trip', () {
    final copy = FaceTemplate.fromJson(enrolled.toJson());
    expect(copy.threshold, enrolled.threshold);
    expect(copy.samples, enrolled.samples);
  });
}
