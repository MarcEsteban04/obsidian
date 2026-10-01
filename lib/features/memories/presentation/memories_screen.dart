import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/section_page.dart';
import '../application/memories_controller.dart';
import '../application/memory_folders_controller.dart';
import '../domain/memory_item.dart';
import 'memory_actions.dart';
import 'memory_selection.dart';
import 'widgets/folder_strip.dart';
import 'widgets/import_progress_banner.dart';
import 'widgets/memory_timeline.dart';

/// Encrypted photo gallery: folders up top, then every photo by month.
class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen>
    with MemorySelection {
  bool _favoritesOnly = false;

  void _setFavoritesOnly(bool value) {
    // A different list is a different selection.
    if (selecting) selectNone();
    setState(() => _favoritesOnly = value);
  }

  void _open(MemoryItem item) {
    context.push(AppRoutes.memoryView(item.id!, favoritesOnly: _favoritesOnly));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(memoriesControllerProvider);
    final progress = ref.watch(memoryImportProgressProvider);
    final hasFolders =
        ref.watch(memoryFoldersControllerProvider).value?.isNotEmpty ?? false;
    final items = async.value ?? const <MemoryItem>[];
    final favorites = items.where((m) => m.isFavorite).length;
    final visible = _favoritesOnly
        ? items.where((m) => m.isFavorite).toList()
        : items;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: selectionFrame(
          items: visible,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: selecting
                      ? selectionHeader(visible)
                      : SectionHeader(
                          title: 'Photos',
                          subtitle: items.isEmpty
                              ? 'The photos that mean the most.'
                              : '${items.length} '
                                    '${items.length == 1 ? 'photo' : 'photos'}, '
                                    'encrypted on this phone.',
                          trailing: CircleIconButton(
                            icon: Icons.add_photo_alternate_outlined,
                            tooltip: 'Add photos',
                            onPressed: () => MemoryActions.add(context, ref),
                          ),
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
              if (items.isNotEmpty || hasFolders)
                SliverPadding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  sliver: SliverToBoxAdapter(
                    // Folders rest while picking photos.
                    child: IgnorePointer(
                      ignoring: selecting,
                      child: AnimatedOpacity(
                        opacity: selecting ? 0.35 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: const FolderStrip(),
                      ),
                    ),
                  ),
                ),
              if (items.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      spacing: 8,
                      children: [
                        FilterPill(
                          label: 'All',
                          count: items.length,
                          active: !_favoritesOnly,
                          color: AppColors.ink,
                          onTap: () => _setFavoritesOnly(false),
                        ),
                        FilterPill(
                          label: 'Favorites',
                          icon: Icons.star_rounded,
                          count: favorites,
                          active: _favoritesOnly,
                          color: AppColors.ink,
                          onTap: () => _setFavoritesOnly(true),
                        ),
                        const Spacer(),
                        if (!selecting)
                          TextButton.icon(
                            onPressed: startSelection,
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: const Text('Select'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.ink,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (async.hasError && items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.error_outline_rounded,
                      color: AppColors.danger,
                      title: "Couldn't open your memories",
                      message: 'Something went wrong reading the vault.',
                    ),
                  ),
                )
              else if (async.isLoading && async.value == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.ink),
                  ),
                )
              else if (items.isEmpty && progress == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.photo_library_rounded,
                      color: AppColors.ink,
                      title: 'No photos yet',
                      message:
                          'Tuck away the photos you treasure, kept apart from '
                          'your gallery and locked behind your PIN.',
                      hint: 'Tap the + button to add some',
                    ),
                  ),
                )
              else if (visible.isEmpty && _favoritesOnly)
                const SliverPadding(
                  padding: EdgeInsets.only(top: AppSpacing.xl),
                  sliver: SliverToBoxAdapter(
                    child: EmptyState(
                      compact: true,
                      icon: Icons.star_outline_rounded,
                      color: AppColors.ink,
                      title: 'No favorites yet',
                      message: 'Open a photo and tap the star to pin it here.',
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: MemoryTimeline(
                      items: visible,
                      onTap: (item) => tapPhoto(item, _open),
                      onLongPress: toggleSelected,
                      selectedIds: selecting ? selectedIds : null,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.navClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
