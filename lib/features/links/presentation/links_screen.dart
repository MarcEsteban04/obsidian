import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_text_field.dart';
import '../../../core/widgets/section_page.dart';
import '../application/links_controller.dart';
import '../domain/link_item.dart';
import 'link_actions.dart';
import 'widgets/link_card.dart';
import 'widgets/link_details_sheet.dart';
import 'widgets/links_filter_bar.dart';

/// Saved links: search, favourites filter, swipe to delete.
class LinksScreen extends ConsumerStatefulWidget {
  const LinksScreen({super.key});

  @override
  ConsumerState<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends ConsumerState<LinksScreen> {
  final _search = TextEditingController();
  String _query = '';
  LinkFilter _filter = LinkFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(LinkItem link) {
    if (_filter == LinkFilter.favorites && !link.isFavorite) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return link.title.toLowerCase().contains(q) ||
        link.url.toLowerCase().contains(q) ||
        link.note.toLowerCase().contains(q);
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(linksControllerProvider);
    final links = async.value ?? const <LinkItem>[];
    final favorites = links.where((l) => l.isFavorite).length;
    final visible = links.where(_matches).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          // Tapping empty space dismisses the search keyboard.
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Links',
                    subtitle: 'Bookmarks worth keeping forever.',
                  ),
                ),
              ),
              if (links.isNotEmpty)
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
                        GlassTextField(
                          controller: _search,
                          hint: 'Search titles, sites, notes',
                          prefixIcon: Icons.search_rounded,
                          textInputAction: TextInputAction.search,
                          onChanged: (value) =>
                              setState(() => _query = value.trim()),
                          suffix: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: _clearSearch,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LinksFilterBar(
                          filter: _filter,
                          allCount: links.length,
                          favoriteCount: favorites,
                          onChanged: (filter) =>
                              setState(() => _filter = filter),
                        ),
                      ],
                    ),
                  ),
                ),
              ..._content(async, links, visible),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.navClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    AsyncValue<List<LinkItem>> async,
    List<LinkItem> links,
    List<LinkItem> visible,
  ) {
    if (async.hasError && links.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              title: "Couldn't open your links",
              message: 'Something went wrong reading the vault.',
            ),
          ),
        ),
      ];
    }
    if (async.isLoading && async.value == null) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.links),
          ),
        ),
      ];
    }
    if (links.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.link_rounded,
              color: AppColors.links,
              title: 'No links yet',
              message:
                  'Save articles, docs and sites you never want to lose, '
                  'each with a note to remember why.',
              hint: 'Tap the + button to add one',
            ),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      final favoritesOnly = _filter == LinkFilter.favorites && _query.isEmpty;
      return [
        SliverPadding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              compact: true,
              icon: favoritesOnly
                  ? Icons.star_outline_rounded
                  : Icons.search_off_rounded,
              color: favoritesOnly ? AppColors.favorite : AppColors.links,
              title: favoritesOnly ? 'No favorites yet' : 'No matches',
              message: favoritesOnly
                  ? 'Tap the star on a link to pin it here.'
                  : 'Nothing matches "$_query".',
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          0,
        ),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _SwipeToDelete(
            link: visible[i],
            child: LinkCard(
              link: visible[i],
              onTap: () => LinkDetailsSheet.show(context, visible[i]),
              onLongPress: () => LinkActions.copy(context, visible[i]),
              onToggleFavorite: () => ref
                  .read(linksControllerProvider.notifier)
                  .toggleFavorite(visible[i]),
            ),
          ),
        ),
      ),
    ];
  }
}

/// Swipe a card left to delete it (with undo).
class _SwipeToDelete extends ConsumerWidget {
  const _SwipeToDelete({required this.link, required this.child});

  final LinkItem link;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(link.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => LinkActions.delete(context, ref, link),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.danger.withValues(alpha: 0.14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: AppColors.danger),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          ],
        ),
      ),
      child: child,
    );
  }
}
