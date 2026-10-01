import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../application/memory_images.dart';

/// Decrypted thumbnail that fades in once ready, over a quiet placeholder.
class MemoryThumbnail extends ConsumerWidget {
  const MemoryThumbnail({
    super.key,
    required this.fileId,
    this.fit = BoxFit.cover,
  });

  final String fileId;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(memoryThumbnailProvider(fileId)).value;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.surfaceRaised),
        if (bytes == null)
          const Center(
            child: Icon(
              Icons.photo_outlined,
              color: AppColors.textMuted,
              size: 28,
            ),
          )
        else
          Image.memory(
            bytes,
            fit: fit,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, wasSync) {
              if (wasSync) return child;
              return AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
                child: child,
              );
            },
          ),
      ],
    );
  }
}
