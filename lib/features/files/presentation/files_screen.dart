import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/file_size.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/section_page.dart';
import '../../../core/widgets/swipe_to_delete.dart';
import '../application/files_controller.dart';
import '../domain/vault_file.dart';
import 'file_actions.dart';
import 'widgets/file_badge.dart';
import 'widgets/file_tile.dart';

/// Important files (PDFs, sheets, documents…), encrypted on this phone.
class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({super.key});

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  final _search = TextEditingController();
  String _query = '';

  /// Null shows everything; [_favorites] shows starred files.
  FileFormat? _format;
  bool _favorites = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(VaultFile file) {
    if (_favorites && !file.isFavorite) return false;
    if (_format != null && file.format != _format) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return file.name.toLowerCase().contains(q) ||
        file.note.toLowerCase().contains(q);
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  void _show({FileFormat? format, bool favorites = false}) => setState(() {
    _format = format;
    _favorites = favorites;
  });

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(filesControllerProvider);
    final files = async.value ?? const <VaultFile>[];
    final formats = [
      for (final f in FileFormat.values)
        if (files.any((file) => file.format == f)) f,
    ];
    final visible = files.where(_matches).toList();
    final totalBytes = files.fold(0, (sum, f) => sum + f.sizeBytes);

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
                          tooltip: 'Add files',
                          onPressed: () => FileActions.add(context, ref),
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
                      title: 'Files',
                      subtitle: files.isEmpty
                          ? 'PDFs, sheets and documents, locked away.'
                          : '${files.length} '
                                '${files.length == 1 ? 'file' : 'files'} · '
                                '${FileSize.format(totalBytes)}, encrypted.',
                    ),
                  ),
                ),
                if (files.isNotEmpty)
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
                            hint: 'Search files',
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
                                  count: files.length,
                                  active: _format == null && !_favorites,
                                  onTap: _show,
                                ),
                                FilterPill(
                                  label: 'Favorites',
                                  icon: Icons.star_rounded,
                                  count: files
                                      .where((f) => f.isFavorite)
                                      .length,
                                  active: _favorites,
                                  onTap: () => _show(favorites: true),
                                ),
                                // Only kinds that are actually here.
                                if (formats.length > 1)
                                  for (final format in formats)
                                    FilterPill(
                                      label: format.plural,
                                      icon: FileBadge.iconOf(format),
                                      count: files
                                          .where((f) => f.format == format)
                                          .length,
                                      active: _format == format,
                                      onTap: () => _show(format: format),
                                    ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ..._content(async, files, visible),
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
    AsyncValue<List<VaultFile>> async,
    List<VaultFile> files,
    List<VaultFile> visible,
  ) {
    if (async.hasError && files.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              title: "Couldn't open your files",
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
    if (files.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.folder_copy_rounded,
              color: AppColors.ink,
              title: 'No files yet',
              message:
                  'Contracts, insurance, tax returns, spreadsheets: any file '
                  'you can’t afford to lose. PDFs, Word, Excel and text open '
                  'right here.',
              hint: 'Tap the + button to add some',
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
                  ? 'No files in this filter yet.'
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
            confirm: () => FileActions.confirmDelete(context, visible[i]),
            onDelete: () =>
                FileActions.delete(context, ref, visible[i], confirmed: true),
            child: FileTile(
              file: visible[i],
              onTap: () => context.push(AppRoutes.fileView(visible[i].id!)),
              onToggleFavorite: () => ref
                  .read(filesControllerProvider.notifier)
                  .toggleFavorite(visible[i]),
            ),
          ),
        ),
      ),
    ];
  }
}
