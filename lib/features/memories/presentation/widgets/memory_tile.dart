import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/memory_item.dart';
import 'memory_thumbnail.dart';

/// One photo in the masonry grid, with its caption over a soft fade.
class MemoryTile extends StatelessWidget {
  const MemoryTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
  });

  final MemoryItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Keeps extreme panoramas and tall screenshots from dominating a column.
  static double aspectOf(MemoryItem item) => item.aspectRatio.clamp(0.62, 1.6);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);

    return Semantics(
      button: true,
      image: true,
      label: item.caption.isEmpty ? 'Memory' : item.caption,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        onLongPress: onLongPress,
        scale: 0.96,
        child: AspectRatio(
          aspectRatio: aspectOf(item),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MemoryThumbnail(fileId: item.fileId),
                if (item.caption.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 28, 12, 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0),
                            Colors.black.withValues(alpha: 0.7),
                          ],
                        ),
                      ),
                      child: Text(
                        item.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                      ),
                    ),
                  ),
                if (item.isFavorite)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                // Hairline edge so dark photos don't melt into the page.
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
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
