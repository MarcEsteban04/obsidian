import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';

/// Confirms deleting a folder. Pops true to delete.
class DeleteFolderSheet extends StatelessWidget {
  const DeleteFolderSheet({
    super.key,
    required this.name,
    required this.photoCount,
  });

  final String name;
  final int photoCount;

  static Future<bool> show(
    BuildContext context, {
    required String name,
    required int photoCount,
  }) async {
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (_) => DeleteFolderSheet(name: name, photoCount: photoCount),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final photos = '$photoCount ${photoCount == 1 ? 'photo' : 'photos'}';

    return AppSheet(
      children: [
        Text('Delete “$name”?', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          photoCount == 0
              ? 'This folder is empty.'
              : 'Only the folder goes. Its $photos stay safe in your vault, '
                    'unsorted.',
          style: text.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _SheetButton(
                label: 'Cancel',
                onTap: () => Navigator.pop(context, false),
              ),
            ),
            Expanded(
              child: _SheetButton(
                label: 'Delete folder',
                danger: true,
                onTap: () => Navigator.pop(context, true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: danger ? AppColors.danger : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: danger ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
