import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/sheet_option_tile.dart';

enum FolderOption { save, rename, delete }

/// Save, rename or delete a folder, from the folder screen's more button.
class FolderOptionsSheet extends StatelessWidget {
  const FolderOptionsSheet({super.key, required this.name});

  final String name;

  static Future<FolderOption?> show(
    BuildContext context, {
    required String name,
  }) {
    return showAppSheet<FolderOption>(
      context,
      builder: (_) => FolderOptionsSheet(name: name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return AppSheet(
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Folder options',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        SheetOptionTile(
          icon: Icons.download_rounded,
          color: AppColors.ink,
          title: 'Save to phone',
          subtitle: 'Copy its photos to your gallery',
          onTap: () => Navigator.pop(context, FolderOption.save),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        SheetOptionTile(
          icon: Icons.edit_outlined,
          color: AppColors.ink,
          title: 'Rename folder',
          subtitle: 'Give it a new name',
          onTap: () => Navigator.pop(context, FolderOption.rename),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        SheetOptionTile(
          icon: Icons.delete_outline_rounded,
          color: AppColors.danger,
          title: 'Delete folder',
          subtitle: 'Its photos stay in the vault',
          onTap: () => Navigator.pop(context, FolderOption.delete),
        ),
      ],
    );
  }
}
