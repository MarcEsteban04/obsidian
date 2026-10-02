import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/file_size.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/favorite_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_option_tile.dart';
import '../../../core/widgets/square_action_button.dart';
import '../../assistant/data/ai_providers.dart';
import '../application/files_controller.dart';
import '../domain/vault_file.dart';
import 'file_actions.dart';
import 'widgets/file_preview_view.dart';

enum _MenuAction { details, extract, delete }

/// One file, shown inside the app when it can be, with ways to open it
/// elsewhere, save a copy, or have Obsidia pull out what's inside.
class FileViewScreen extends ConsumerWidget {
  const FileViewScreen({super.key, required this.fileId});

  final int fileId;

  Future<void> _menu(
    BuildContext context,
    WidgetRef ref,
    VaultFile file,
  ) async {
    final action = await showAppSheet<_MenuAction>(
      context,
      builder: (_) => _FileMenuSheet(file: file),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _MenuAction.details:
        await FileActions.editDetails(context, ref, file);
      case _MenuAction.extract:
        await FileActions.extract(context, ref, file);
      case _MenuAction.delete:
        if (await FileActions.delete(context, ref, file) && context.mounted) {
          context.pop();
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final file = ref
        .watch(filesControllerProvider)
        .value
        ?.where((f) => f.id == fileId)
        .firstOrNull;
    if (file == null) {
      return const AppBackground(child: SizedBox.expand());
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.baseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            [
                              file.extension.isEmpty
                                  ? file.format.label
                                  : file.extension.toUpperCase(),
                              FileSize.format(file.sizeBytes),
                              'added ${RelativeDate.inline(file.createdAt)}',
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FavoriteButton(
                      isFavorite: file.isFavorite,
                      onPressed: () => ref
                          .read(filesControllerProvider.notifier)
                          .toggleFavorite(file),
                    ),
                  ],
                ),
              ),
              if (file.note.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: AppColors.surface,
                  ),
                  child: Text(
                    file.note,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              Expanded(
                child: FilePreviewView(
                  file: file,
                  onOpenElsewhere: () => FileActions.openElsewhere(ref, file),
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: Row(
                  spacing: AppSpacing.sm + 2,
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Open in…',
                        icon: Icons.open_in_new_rounded,
                        onPressed: () => FileActions.openElsewhere(ref, file),
                      ),
                    ),
                    SquareActionButton(
                      icon: Icons.download_rounded,
                      label: 'Save a copy',
                      onTap: () => FileActions.saveCopy(ref, file),
                    ),
                    SquareActionButton(
                      icon: Icons.more_horiz_rounded,
                      label: 'More',
                      onTap: () => _menu(context, ref, file),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileMenuSheet extends StatelessWidget {
  const _FileMenuSheet({required this.file});

  final VaultFile file;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppSheet(
      children: [
        Text(file.baseName, style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xl),
        SheetOptionTile(
          icon: Icons.edit_outlined,
          color: AppColors.ink,
          title: 'Rename or add a note',
          subtitle: 'Say why this file matters',
          onTap: () => Navigator.pop(context, _MenuAction.details),
        ),
        if (AiProviders.available && FileActions.canExtract(file)) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          SheetOptionTile(
            icon: Icons.auto_awesome_rounded,
            color: AppColors.ink,
            title: 'Pull out logins and notes',
            subtitle: 'Obsidia reads it and suggests what to save',
            onTap: () => Navigator.pop(context, _MenuAction.extract),
          ),
        ],
        const SizedBox(height: AppSpacing.sm + 2),
        SheetOptionTile(
          icon: Icons.delete_outline_rounded,
          color: AppColors.danger,
          title: 'Delete file',
          subtitle: 'Kept in Recently deleted for 30 days',
          onTap: () => Navigator.pop(context, _MenuAction.delete),
        ),
      ],
    );
  }
}
