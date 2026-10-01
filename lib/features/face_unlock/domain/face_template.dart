import 'dart:math' as math;

/// Your enrolled face: a few face-model signatures taken at slightly
/// different angles, and how close a new look must be to count as you.
class FaceTemplate {
  const FaceTemplate({required this.samples, required this.threshold});

  /// Unit-length embeddings captured during enrollment.
  final List<List<double>> samples;

  /// Minimum similarity (cosine, -1..1) to accept a face.
  final double threshold;

  /// Never accept below this, however consistent enrollment was.
  static const minThreshold = 0.6;
  static const maxThreshold = 0.82;

  /// How far below enrollment's own consistency a match may fall.
  static const margin = 0.12;

  /// Builds the template from enrollment [samples], setting the bar from
  /// how alike those samples were to each other: a steady enrollment earns
  /// a stricter bar.
  factory FaceTemplate.fromSamples(List<List<double>> samples) {
    final unit = [for (final s in samples) normalize(s)];
    var total = 0.0;
    var pairs = 0;
    for (var i = 0; i < unit.length; i++) {
      for (var j = i + 1; j < unit.length; j++) {
        total += cosine(unit[i], unit[j]);
        pairs++;
      }
    }
    final consistency = pairs == 0 ? 1.0 : total / pairs;
    return FaceTemplate(
      samples: unit,
      threshold: (consistency - margin).clamp(minThreshold, maxThreshold),
    );
  }

  /// How much [embedding] looks like the enrolled face: the mean of its two
  /// best matches, so one lucky sample can't carry it.
  double score(List<double> embedding) {
    final probe = normalize(embedding);
    final sims = [for (final s in samples) cosine(s, probe)]
      ..sort((a, b) => b.compareTo(a));
    if (sims.isEmpty) return -1;
    if (sims.length == 1) return sims.first;
    return (sims[0] + sims[1]) / 2;
  }

  bool matches(List<double> embedding) => score(embedding) >= threshold;

  static List<double> normalize(List<double> v) {
    var sum = 0.0;
    for (final x in v) {
      sum += x * x;
    }
    final length = math.sqrt(sum);
    if (length == 0) return List.of(v);
    return [for (final x in v) x / length];
  }

  /// Cosine similarity of two unit vectors.
  static double cosine(List<double> a, List<double> b) {
    var dot = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }

  Map<String, Object> toJson() => {'samples': samples, 'threshold': threshold};

  factory FaceTemplate.fromJson(Map<String, Object?> json) => FaceTemplate(
    samples: [
      for (final s in json['samples']! as List)
        [for (final x in s as List) (x as num).toDouble()],
    ],
    threshold: (json['threshold']! as num).toDouble(),
  );
}
