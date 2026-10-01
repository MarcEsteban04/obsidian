import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Letter tile standing in for a site icon. Fetching real favicons would
/// leak activity to the network, so each name gets a stable colour instead.
class LetterAvatar extends StatelessWidget {
  const LetterAvatar({super.key, required this.text, this.size = 46});

  /// Source of the letter and colour, e.g. a host or a title.
  final String text;
  final double size;

  static const _palette = [
    AppColors.links,
    AppColors.memories,
    AppColors.accentBright,
    AppColors.success,
    AppColors.favorite,
    Color(0xFFFF9F6B),
  ];

  static Color colorFor(String text) {
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final color = text.isEmpty ? AppColors.textMuted : colorFor(text);
    final letter = text.isEmpty ? '?' : text.characters.first.toUpperCase();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: color,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
