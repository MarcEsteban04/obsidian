import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_sheet.dart';
import '../../../../core/widgets/sheet_option_tile.dart';

enum MemorySource { gallery, camera }

/// Asks where new memories should come from.
class AddMemorySheet extends StatelessWidget {
  const AddMemorySheet({super.key});

  static Future<MemorySource?> show(BuildContext context) {
    return showGlassSheet<MemorySource>(
      context,
      builder: (_) => const AddMemorySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return GlassSheet(
      children: [
        Text('Add memories', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Photos are encrypted the moment they enter the vault.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        SheetOptionTile(
          icon: Icons.photo_library_rounded,
          color: AppColors.memories,
          title: 'Choose from gallery',
          subtitle: 'Pick one or many photos',
          onTap: () => Navigator.pop(context, MemorySource.gallery),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        SheetOptionTile(
          icon: Icons.photo_camera_rounded,
          color: AppColors.links,
          title: 'Take a photo',
          subtitle: 'Straight into the vault',
          onTap: () => Navigator.pop(context, MemorySource.camera),
        ),
      ],
    );
  }
}
