import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/vault_island.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/memories_controller.dart';
import '../application/memory_folders_controller.dart';
import '../domain/memory_folder.dart';
import 'memory_actions.dart';
import 'memory_selection.dart';
import 'widgets/folder_options_sheet.dart';
import 'widgets/import_progress_banner.dart';
import 'widgets/memory_timeline.dart';

/// One folder's photos, with add, rename and delete.
class MemoryFolderScreen extends ConsumerStatefulWidget {
  const MemoryFolderScreen({super.key, required this.folderId});

  final int folderId;

  @override
  ConsumerState<MemoryFolderScreen> createState() => _MemoryFolderScreenState();
}

class _MemoryFolderScreenState extends ConsumerState<MemoryFolderScreen>
    with MemorySelection {
  int get folderId => widget.folderId;

  Future<void> _options(MemoryFolder folder) async {
    final option = await FolderOptionsSheet.show(context, name: folder.name);
    if (option == null || !mounted) return;
    switch (option) {
      case FolderOption.save:
        final photos = (ref.read(memoriesControllerProvider).value ?? const [])
            .where((m) => m.folderId == folderId)
            .toList();
        if (photos.isEmpty) {
          VaultIsland.show(
            'This folder has no photos yet',
            tone: IslandTone.info,
          );
          return;
        }
        await MemoryActions.saveToGallery(context, ref, photos);
      case FolderOption.rename:
        await MemoryActions.renameFolder(context, ref, folder);
      case FolderOption.delete:
        final deleted = await MemoryActions.deleteFolder(context, ref, folder);
        if (deleted && mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
              : selectionFrame(
                  items: items,
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.md,
                          AppSpacing.page,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: selecting
                              ? selectionHeader(items)
                              : Row(
                                  spacing: AppSpacing.sm,
                                  children: [
                                    CircleIconButton(
                                      icon: Icons.arrow_back_rounded,
                                      tooltip: 'Back',
                                      onPressed: () => context.pop(),
                                    ),
                                    const Spacer(),
                                    if (items.isNotEmpty)
                                      CircleIconButton(
                                        icon: Icons.check_circle_outline,
                                        tooltip: 'Select photos',
                                        onPressed: startSelection,
                                      ),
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
                                      onPressed: () => _options(folder),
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
                                      'or select photos in Photos and move '
                                      'them here.',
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
                              onTap: (item) => tapPhoto(
                                item,
                                (item) => context.push(
                                  AppRoutes.memoryView(
                                    item.id!,
                                    folderId: folderId,
                                  ),
                                ),
                              ),
                              onLongPress: toggleSelected,
                              selectedIds: selecting ? selectedIds : null,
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
      ),
    );
  }
}
