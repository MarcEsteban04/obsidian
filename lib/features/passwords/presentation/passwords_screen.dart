import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/circle_icon_button.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/section_page.dart';
import '../../../core/widgets/swipe_to_delete.dart';
import '../application/password_health.dart';
import '../application/passwords_controller.dart';
import '../domain/password_entry.dart';
import 'password_actions.dart';
import 'widgets/password_card.dart';
import 'widgets/password_details_sheet.dart';
import 'widgets/password_health_card.dart';
import 'widgets/passwords_filter_bar.dart';

/// Saved logins: vault health, search, filters, swipe to delete.
class PasswordsScreen extends ConsumerStatefulWidget {
  const PasswordsScreen({super.key});

  @override
  ConsumerState<PasswordsScreen> createState() => _PasswordsScreenState();
}

class _PasswordsScreenState extends ConsumerState<PasswordsScreen> {
  final _search = TextEditingController();
  String _query = '';
  PasswordFilter _filter = PasswordFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(PasswordEntry e, PasswordHealth health) {
    switch (_filter) {
      case PasswordFilter.favorites when !e.isFavorite:
      case PasswordFilter.attention when !health.needsAttention(e):
        return false;
      default:
    }
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return e.title.toLowerCase().contains(q) ||
        e.username.toLowerCase().contains(q) ||
        e.website.toLowerCase().contains(q) ||
        e.note.toLowerCase().contains(q);
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(passwordsControllerProvider);
    final health = ref.watch(passwordHealthProvider);
    final entries = async.value ?? const <PasswordEntry>[];
    final visible = entries.where((e) => _matches(e, health)).toList();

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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Passwords',
                    subtitle: 'Every login, one locked drawer.',
                    trailing: CircleIconButton(
                      icon: Icons.add_rounded,
                      tooltip: 'New password',
                      onPressed: () => context.push(AppRoutes.passwordNew),
                    ),
                  ),
                ),
              ),
              if (entries.isNotEmpty)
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
                        PasswordHealthCard(health: health),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          controller: _search,
                          hint: 'Search names, usernames, sites',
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
                        PasswordsFilterBar(
                          filter: _filter,
                          allCount: entries.length,
                          favoriteCount: entries
                              .where((e) => e.isFavorite)
                              .length,
                          attentionCount: health.attentionCount,
                          onChanged: (filter) =>
                              setState(() => _filter = filter),
                        ),
                      ],
                    ),
                  ),
                ),
              ..._content(async, entries, visible, health),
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
    AsyncValue<List<PasswordEntry>> async,
    List<PasswordEntry> entries,
    List<PasswordEntry> visible,
    PasswordHealth health,
  ) {
    if (async.hasError && entries.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              title: "Couldn't open your passwords",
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
    if (entries.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.key_rounded,
              color: AppColors.ink,
              title: 'No passwords yet',
              message:
                  'Store usernames, passwords and notes for your accounts. '
                  'They never leave this phone.',
              hint: 'Tap the + button to add one',
            ),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      final (icon, color, title, message) = switch (_filter) {
        _ when _query.isNotEmpty => (
          Icons.search_off_rounded,
          AppColors.ink,
          'No matches',
          'Nothing matches "$_query".',
        ),
        PasswordFilter.favorites => (
          Icons.star_outline_rounded,
          AppColors.ink,
          'No favorites yet',
          'Star a login in its details to pin it here.',
        ),
        PasswordFilter.attention => (
          Icons.verified_user_rounded,
          AppColors.success,
          'All clear',
          'No weak or reused passwords. Nicely done.',
        ),
        PasswordFilter.all => (
          Icons.search_off_rounded,
          AppColors.ink,
          'No matches',
          'Nothing to show.',
        ),
      };
      return [
        SliverPadding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              compact: true,
              icon: icon,
              color: color,
              title: title,
              message: message,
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
          itemBuilder: (context, i) {
            final entry = visible[i];
            return SwipeToDelete(
              itemKey: ValueKey(entry.id),
              confirm: () => PasswordActions.confirmDelete(context, entry),
              onDelete: () =>
                  PasswordActions.delete(context, ref, entry, confirmed: true),
              child: PasswordCard(
                entry: entry,
                isReused: health.isReused(entry),
                onTap: () => PasswordDetailsSheet.show(context, entry),
                onCopy: () => PasswordActions.copyPassword(context, entry),
              ),
            );
          },
        ),
      ),
    ];
  }
}
