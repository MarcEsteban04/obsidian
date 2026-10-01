import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/memory_item.dart';
import 'memory_thumbnail.dart';

/// Up to three photos fanned out like a small stack of prints.
class PhotoStack extends StatelessWidget {
  const PhotoStack({super.key, required this.items, this.size = 44});

  final List<MemoryItem> items;
  final double size;

  static const _shown = 3;
  static const _angles = [0.0, 0.12, -0.12];

  @override
  Widget build(BuildContext context) {
    final shown = items.take(_shown).toList();
    final step = size * 0.32;

    return SizedBox(
      width: size + step * (shown.length - 1),
      height: size,
      child: Stack(
        children: [
          // Back to front, so the first photo sits on top.
          for (final (i, item) in shown.indexed.toList().reversed)
            Positioned(
              left: step * i,
              child: Transform.rotate(
                angle: _angles[i],
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: MemoryThumbnail(fileId: item.fileId),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
