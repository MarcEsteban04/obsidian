import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/memories_controller.dart';
import '../application/memory_folders_controller.dart';
import '../domain/memory_folder.dart';
import '../domain/memory_item.dart';
import 'memory_actions.dart';
import 'widgets/folder_options_sheet.dart';
import 'widgets/import_progress_banner.dart';
import 'widgets/memory_timeline.dart';

/// One folder's photos, with add, rename and delete.
class MemoryFolderScreen extends ConsumerWidget {
  const MemoryFolderScreen({super.key, required this.folderId});

  final int folderId;

  Future<void> _options(
    BuildContext context,
    WidgetRef ref,
    MemoryFolder folder,
  ) async {
    final option = await FolderOptionsSheet.show(context, name: folder.name);
    if (option == null || !context.mounted) return;
    switch (option) {
      case FolderOption.rename:
        await MemoryActions.renameFolder(context, ref, folder);
      case FolderOption.delete:
        final deleted = await MemoryActions.deleteFolder(context, ref, folder);
        if (deleted && context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(memoryFoldersControllerProvider).value;
    final folder = folders?.where((f) => f.id == folderId).firstOrNull;
    final items = (ref.watch(memoriesControllerProvider).value ?? const [])
        .where((m) => m.folderId == folderId)
        .toList();
    final progress = ref.watch(memoryImportProgressProvider);
    final text = Theme.of(context).textTheme;

    // Opaque, so the Photos grid underneath doesn't show through while
    // this slides in.
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: folder == null
              ? const SizedBox.shrink()
              : CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.md,
                        AppSpacing.page,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          spacing: AppSpacing.sm,
                          children: [
                            CircleIconButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              onPressed: () => context.pop(),
                            ),
                            const Spacer(),
                            CircleIconButton(
                              icon: Icons.add_photo_alternate_outlined,
                              tooltip: 'Add photos',
                              onPressed: () => MemoryActions.add(
                                context,
                                ref,
                                folderId: folderId,
                              ),
                            ),
                            CircleIconButton(
                              icon: Icons.more_horiz_rounded,
                              tooltip: 'Folder options',
                              onPressed: () => _options(context, ref, folder),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.lg,
                        AppSpacing.page,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              spacing: 6,
                              children: [
                                const Icon(
                                  Icons.folder_rounded,
                                  size: 16,
                                  color: AppColors.textMuted,
                                ),
                                Text(
                                  'FOLDER',
                                  style: text.labelSmall?.copyWith(
                                    color: AppColors.textMuted,
                                    letterSpacing: 1.6,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              folder.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.headlineMedium?.copyWith(
                                fontSize: 34,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${items.length} '
                              '${items.length == 1 ? 'photo' : 'photos'}',
                              style: text.bodyLarge?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (progress != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.lg,
                          AppSpacing.page,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ImportProgressBanner(
                            done: progress.done,
                            total: progress.total,
                          ),
                        ),
                      ),
                    if (items.isEmpty && progress == null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.page,
                            0,
                            AppSpacing.page,
                            AppSpacing.navClearance,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const EmptyState(
                                icon: Icons.folder_open_rounded,
                                color: AppColors.ink,
                                title: 'Nothing in here yet',
                                message:
                                    'Add new photos straight into this folder, '
                                    'or long-press any photo in Photos to '
                                    'move it here.',
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              PrimaryButton(
                                label: 'Add photos',
                                icon: Icons.add_rounded,
                                onPressed: () => MemoryActions.add(
                                  context,
                                  ref,
                                  folderId: folderId,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.xl,
                          AppSpacing.page,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: MemoryTimeline(
                            items: items,
                            onTap: (MemoryItem item) => context.push(
                              AppRoutes.memoryView(
                                item.id!,
                                folderId: folderId,
                              ),
                            ),
                            onLongPress: (item) =>
                                MemoryActions.moveToFolder(context, ref, item),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacing.navClearance),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
