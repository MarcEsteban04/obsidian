import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/section_page.dart';
import '../application/memories_controller.dart';
import '../domain/memory_item.dart';
import 'memory_actions.dart';
import 'widgets/import_progress_banner.dart';
import 'widgets/memory_masonry.dart';

/// Encrypted photo gallery, grouped by month.
class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  bool _favoritesOnly = false;

  void _open(MemoryItem item) {
    context.push(AppRoutes.memoryView(item.id!, favoritesOnly: _favoritesOnly));
  }

  /// Consecutive runs of the (newest-first) list that share a month.
  static List<(String, List<MemoryItem>)> _byMonth(List<MemoryItem> items) {
    final groups = <(String, List<MemoryItem>)>[];
    for (final item in items) {
      final label = RelativeDate.monthYear(item.createdAt);
      if (groups.isEmpty || groups.last.$1 != label) {
        groups.add((label, []));
      }
      groups.last.$2.add(item);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(memoriesControllerProvider);
    final progress = ref.watch(memoryImportProgressProvider);
    final items = async.value ?? const <MemoryItem>[];
    final favorites = items.where((m) => m.isFavorite).length;
    final visible = _favoritesOnly
        ? items.where((m) => m.isFavorite).toList()
        : items;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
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
                child: SectionHeader(
                  title: 'Memories',
                  subtitle: items.isEmpty
                      ? 'The photos that mean the most.'
                      : '${items.length} '
                            '${items.length == 1 ? 'photo' : 'photos'}, '
                            'encrypted on this phone.',
                  trailing: GlassIconButton(
                    icon: Icons.add_photo_alternate_outlined,
                    tooltip: 'Add memories',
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
                        color: AppColors.memories,
                        onTap: () => setState(() => _favoritesOnly = false),
                      ),
                      FilterPill(
                        label: 'Favorites',
                        icon: Icons.star_rounded,
                        count: favorites,
                        active: _favoritesOnly,
                        color: AppColors.favorite,
                        onTap: () => setState(() => _favoritesOnly = true),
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
                  child: CircularProgressIndicator(color: AppColors.memories),
                ),
              )
            else if (items.isEmpty && progress == null)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: EmptyState(
                    icon: Icons.photo_library_rounded,
                    color: AppColors.memories,
                    title: 'No memories yet',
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
                    color: AppColors.favorite,
                    title: 'No favorites yet',
                    message: 'Open a photo and tap the star to pin it here.',
                  ),
                ),
              )
            else
              for (final (month, group) in _byMonth(visible))
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              month,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${group.length}',
                              style: text.labelLarge?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        MemoryMasonry(items: group, onTap: _open),
                      ],
                    ),
                  ),
                ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.navClearance),
            ),
          ],
        ),
      ),
    );
  }
}
