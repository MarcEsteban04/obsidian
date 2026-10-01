import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/memories_controller.dart';
import '../../application/memory_folders_controller.dart';
import '../memory_actions.dart';
import 'folder_card.dart';

/// "Folders" heading with a horizontally scrolling row of folder cards,
/// ending with a "New folder" card. Before the first folder exists it's
/// just a slim prompt.
class FolderStrip extends ConsumerWidget {
  const FolderStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final folders = ref.watch(memoryFoldersControllerProvider).value ?? [];
    final memories = ref.watch(memoriesControllerProvider).value ?? [];

    Future<void> create() async {
      final folder = await MemoryActions.createFolder(context, ref);
      if (folder != null && context.mounted) {
        context.push(AppRoutes.memoryFolder(folder.id!));
      }
    }

    if (folders.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: FolderPromptCard(onTap: create),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              Text(
                'Folders',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '${folders.length}',
                style: text.labelLarge?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              for (final folder in folders)
                Builder(
                  builder: (context) {
                    // Memories are newest first, so the first match is the
                    // freshest cover.
                    final inside = memories
                        .where((m) => m.folderId == folder.id)
                        .toList();
                    return FolderCard(
                      name: folder.name,
                      count: inside.length,
                      coverFileId: inside.firstOrNull?.fileId,
                      onTap: () =>
                          context.push(AppRoutes.memoryFolder(folder.id!)),
                      onLongPress: () =>
                          MemoryActions.renameFolder(context, ref, folder),
                    );
                  },
                ),
              NewFolderCard(onTap: create),
            ],
          ),
        ),
      ],
    );
  }
}
