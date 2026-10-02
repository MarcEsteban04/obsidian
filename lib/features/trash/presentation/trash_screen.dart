import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_page.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/trash_controller.dart';
import '../domain/trash_entry.dart';
import 'widgets/trash_tile.dart';

/// Recently deleted: everything deleted in the last 30 days, ready to be
/// restored or erased for good.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  TrashKind? _filter;

  TrashController get _trash => ref.read(trashControllerProvider.notifier);

  static String _home(TrashKind kind) => switch (kind) {
    TrashKind.link => 'Links',
    TrashKind.login => 'Passwords',
    TrashKind.note => 'Notes',
    TrashKind.photo => 'Photos',
    TrashKind.card => 'Wallet',
    TrashKind.file => 'Files',
  };

  Future<void> _open(TrashEntry entry) async {
    final choice = await showAppSheet<bool>(
      context,
      builder: (_) => _EntrySheet(entry: entry),
    );
    if (choice == null || !mounted) return;
    if (choice) {
      await _trash.restore(entry);
      VaultIsland.show('Restored to ${_home(entry.kind)}');
    } else {
      final confirmed = await ConfirmSheet.show(
        context,
        title: 'Erase forever?',
        message: "This can't be undone.",
        icon: Icons.delete_forever_outlined,
        confirmLabel: 'Erase',
        preview: ConfirmPreview(
          leading: TrashLeading(entry: entry, size: 44),
          title: entry.title,
          subtitle: entry.subtitle,
        ),
      );
      if (!confirmed) return;
      await _trash.erase([entry]);
      VaultIsland.show('Erased for good', tone: IslandTone.deleted);
    }
  }

  Future<void> _empty(List<TrashEntry> all) async {
    final confirmed = await ConfirmSheet.show(
      context,
      title: 'Empty Recently deleted?',
      message:
          '${all.length} ${all.length == 1 ? 'item is' : 'items are'} erased '
          "for good. This can't be undone.",
      icon: Icons.delete_sweep_outlined,
      confirmLabel: 'Empty',
    );
    if (!confirmed) return;
    HapticFeedback.heavyImpact();
    await _trash.emptyAll();
    VaultIsland.show('Recently deleted is empty', tone: IslandTone.deleted);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(trashControllerProvider);
    final all = async.value ?? const <TrashEntry>[];
    final now = DateTime.now();
    final kinds = [
      for (final kind in TrashKind.values)
        if (all.any((e) => e.kind == kind)) kind,
    ];
    // A filter whose last item just left falls back to everything.
    final filter = kinds.contains(_filter) ? _filter : null;
    final visible = filter == null
        ? all
        : all.where((e) => e.kind == filter).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                      if (all.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _empty(all),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 19,
                          ),
                          label: const Text('Empty'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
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
                    title: 'Recently deleted',
                    subtitle: all.isEmpty
                        ? 'Deleted things wait here for 30 days.'
                        : '${all.length} '
                              '${all.length == 1 ? 'item' : 'items'}, '
                              'erased for good after 30 days.',
                  ),
                ),
              ),
              if (kinds.length > 1)
                SliverPadding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  sliver: SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.page,
                      ),
                      child: Row(
                        spacing: 8,
                        children: [
                          FilterPill(
                            label: 'All',
                            count: all.length,
                            active: filter == null,
                            onTap: () => setState(() => _filter = null),
                          ),
                          for (final kind in kinds)
                            FilterPill(
                              label: _home(kind),
                              icon: TrashLeading.iconFor(kind),
                              count: all.where((e) => e.kind == kind).length,
                              active: filter == kind,
                              onTap: () => setState(() => _filter = kind),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (async.isLoading && async.value == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.ink),
                  ),
                )
              else if (all.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.restore_from_trash_rounded,
                      color: AppColors.ink,
                      title: 'Nothing here',
                      message:
                          'Delete something and it waits here for 30 days, '
                          'so a slip of the thumb is never final.',
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => TrashTile(
                      key: ValueKey('${visible[i].kind}-${visible[i].id}'),
                      entry: visible[i],
                      now: now,
                      onTap: () => _open(visible[i]),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What you can do with one deleted item. Pops true to restore, false to
/// erase forever.
class _EntrySheet extends StatelessWidget {
  const _EntrySheet({required this.entry});

  final TrashEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final days = entry.daysLeftAt(now);

    return AppSheet(
      children: [
        Row(
          children: [
            TrashLeading(entry: entry, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  if (entry.subtitle.isNotEmpty)
                    Text(
                      entry.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surface,
          ),
          child: Row(
            children: [
              DaysLeftRing(days: days, remaining: entry.remainingAt(now)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      days == 0
                          ? 'Erased today'
                          : 'Erased in $days ${days == 1 ? 'day' : 'days'}',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Deleted ${RelativeDate.full(entry.deletedAt)}',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: 'Restore',
          icon: Icons.restore_rounded,
          onPressed: () => Navigator.pop(context, true),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton.icon(
            onPressed: () => Navigator.pop(context, false),
            icon: const Icon(Icons.delete_forever_outlined, size: 19),
            label: const Text('Erase forever'),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          ),
        ),
      ],
    );
  }
}
