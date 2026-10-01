import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/section_page.dart';
import '../../../core/widgets/swipe_to_delete.dart';
import '../application/notes_controller.dart';
import '../domain/note_item.dart';
import 'note_actions.dart';
import 'widgets/note_card.dart';

enum _NoteFilter { all, favorites, sensitive }

/// Secure notes: search, filters, swipe to delete.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _NoteFilter _filter = _NoteFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(NoteItem note) {
    if (_filter == _NoteFilter.favorites && !note.isFavorite) return false;
    if (_filter == _NoteFilter.sensitive && !note.isSensitive) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    // Sensitive bodies stay out of search, like they stay out of previews.
    return note.title.toLowerCase().contains(q) ||
        (!note.isSensitive && note.body.toLowerCase().contains(q));
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notesControllerProvider);
    final notes = async.value ?? const <NoteItem>[];
    final visible = notes.where(_matches).toList();

    // Opaque, so Home doesn't show through while this slides in.
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                      children: [
                        CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => context.pop(),
                        ),
                        const Spacer(),
                        CircleIconButton(
                          icon: Icons.add_rounded,
                          tooltip: 'New note',
                          onPressed: () => context.push(AppRoutes.noteNew),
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
                    child: SectionHeader(
                      title: 'Notes',
                      subtitle: notes.isEmpty
                          ? 'Codes, numbers and details to keep safe.'
                          : '${notes.length} '
                                '${notes.length == 1 ? 'note' : 'notes'}, '
                                'encrypted on this phone.',
                    ),
                  ),
                ),
                if (notes.isNotEmpty)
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
                          AppTextField(
                            controller: _search,
                            hint: 'Search notes',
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
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              spacing: 8,
                              children: [
                                FilterPill(
                                  label: 'All',
                                  count: notes.length,
                                  active: _filter == _NoteFilter.all,
                                  onTap: () =>
                                      setState(() => _filter = _NoteFilter.all),
                                ),
                                FilterPill(
                                  label: 'Favorites',
                                  icon: Icons.star_rounded,
                                  count: notes
                                      .where((n) => n.isFavorite)
                                      .length,
                                  active: _filter == _NoteFilter.favorites,
                                  onTap: () => setState(
                                    () => _filter = _NoteFilter.favorites,
                                  ),
                                ),
                                FilterPill(
                                  label: 'Sensitive',
                                  icon: Icons.lock_rounded,
                                  count: notes
                                      .where((n) => n.isSensitive)
                                      .length,
                                  active: _filter == _NoteFilter.sensitive,
                                  onTap: () => setState(
                                    () => _filter = _NoteFilter.sensitive,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ..._content(async, notes, visible),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.navClearance),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    AsyncValue<List<NoteItem>> async,
    List<NoteItem> notes,
    List<NoteItem> visible,
  ) {
    if (async.hasError && notes.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              title: "Couldn't open your notes",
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
          child: Center(child: CircularProgressIndicator(color: AppColors.ink)),
        ),
      ];
    }
    if (notes.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.sticky_note_2_rounded,
              color: AppColors.ink,
              title: 'No notes yet',
              message:
                  'Recovery codes, Wi-Fi passwords, ID numbers: anything '
                  "that isn't a link or a login.",
              hint: 'Tap the + button to write one',
            ),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              compact: true,
              icon: _query.isEmpty
                  ? Icons.filter_list_off_rounded
                  : Icons.search_off_rounded,
              color: AppColors.ink,
              title: 'No matches',
              message: _query.isEmpty
                  ? 'No notes in this filter yet.'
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
          itemBuilder: (context, i) => SwipeToDelete(
            itemKey: ValueKey(visible[i].id),
            confirm: () => NoteActions.confirmDelete(context, visible[i]),
            onDelete: () =>
                NoteActions.delete(context, ref, visible[i], confirmed: true),
            child: NoteCard(
              note: visible[i],
              onTap: () => context.push(AppRoutes.noteView(visible[i].id!)),
              onToggleFavorite: () => ref
                  .read(notesControllerProvider.notifier)
                  .toggleFavorite(visible[i]),
            ),
          ),
        ),
      ),
    ];
  }
}
