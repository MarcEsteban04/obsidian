import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'sparkle_field.dart';

/// Inviting placeholder: a glowing icon tile with sparkles, a title, a
/// message and an optional hint pill underneath.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.hint,
    this.compact = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  /// Short call to action shown as a pill, e.g. "Tap the + button".
  final String? hint;

  /// Smaller orb, for inline states like "no search results".
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final orb = compact ? 130.0 : 200.0;
    final tile = compact ? 72.0 : 104.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: orb,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Concentric hairline rings, like ripples around the tile.
              for (final scale in [1.0, 0.76, 0.52])
                Container(
                  width: orb * scale,
                  height: orb * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scale == 0.52 ? AppColors.surface : null,
                    border: Border.all(
                      color: AppColors.border.withValues(
                        alpha: scale == 1.0 ? 0.6 : 1,
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: SparkleField(
                  count: compact ? 5 : 8,
                  color: AppColors.textMuted,
                ),
              ),
              Container(
                width: tile * 0.72,
                height: tile * 0.72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(tile / 4),
                  color: color,
                ),
                child: Icon(icon, size: tile * 0.34, color: AppColors.onInk),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              color: AppColors.background,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add_rounded, size: 16, color: AppColors.ink),
                const SizedBox(width: 6),
                Text(
                  hint!,
                  style: text.labelLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
