import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';

/// Bento tile for one vault space, lit by its section colour.
/// [wide] lays it out as a horizontal strip instead of a tall tile.
class SpaceCard extends StatelessWidget {
  const SpaceCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.caption,
    required this.onTap,
    this.wide = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String caption;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(26);

    final iconTile = Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: color, size: 23),
    );
    final arrow = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.06),
      ),
      child: const Icon(
        Icons.arrow_outward_rounded,
        size: 17,
        color: AppColors.textSecondary,
      ),
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );

    return Semantics(
      button: true,
      label: '$title, $caption',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: wide ? 96 : 168,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceRaised.withValues(alpha: 0.92),
                AppColors.surface.withValues(alpha: 0.92),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                // Coloured light pooling in the top-left corner.
                Positioned(
                  top: -60,
                  left: -60,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: 0.26),
                          color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Oversized watermark glyph.
                Positioned(
                  right: wide ? 44 : -18,
                  bottom: wide ? -30 : -24,
                  child: Transform.rotate(
                    angle: -0.25,
                    child: Icon(
                      icon,
                      size: wide ? 100 : 112,
                      color: color.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: wide
                      ? Row(
                          children: [
                            iconTile,
                            const SizedBox(width: 14),
                            Expanded(child: labels),
                            arrow,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [iconTile, const Spacer(), arrow]),
                            const Spacer(),
                            labels,
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
