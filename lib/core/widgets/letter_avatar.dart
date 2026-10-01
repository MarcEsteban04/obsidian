import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Monogram tile standing in for a site icon. Fetching real favicons would
/// leak activity to the network, so each name gets a stable tone instead:
/// one of a few greys, or solid ink, picked from the text.
class LetterAvatar extends StatelessWidget {
  const LetterAvatar({super.key, required this.text, this.size = 46});

  /// Source of the letter and tone, e.g. a host or a title.
  final String text;
  final double size;

  static const _tones = [
    (fill: AppColors.ink, letter: AppColors.onInk),
    (fill: AppColors.surfaceHighlight, letter: AppColors.ink),
    (fill: Color(0xFF3A3A3A), letter: AppColors.onInk),
    (fill: AppColors.surface, letter: AppColors.ink),
  ];

  static int _hash(String text) {
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }

  @override
  Widget build(BuildContext context) {
    final tone = text.isEmpty
        ? _tones.last
        : _tones[_hash(text) % _tones.length];
    final letter = text.isEmpty ? '?' : text.characters.first.toUpperCase();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        color: tone.fill,
        border: tone.fill == AppColors.surface
            ? Border.all(color: AppColors.border)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: text.isEmpty ? AppColors.textMuted : tone.letter,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
