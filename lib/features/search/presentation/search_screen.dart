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
import '../../../core/widgets/letter_avatar.dart';
import '../../assistant/presentation/widgets/ask_obsidia_card.dart';
import '../../files/presentation/widgets/file_badge.dart';
import '../../links/presentation/widgets/link_details_sheet.dart';
import '../../memories/presentation/widgets/memory_thumbnail.dart';
import '../../passwords/presentation/widgets/password_details_sheet.dart';
import '../../wallet/presentation/widgets/card_kind_icon.dart';
import '../application/vault_search.dart';
import 'widgets/search_result_tile.dart';

/// One search box for the whole vault: links, logins, notes, folders and
/// photo captions, with Obsidia a tap away when search isn't enough.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim();
    final results = ref.watch(vaultSearchProvider(query));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: AppTextField(
                        controller: _query,
                        autofocus: true,
                        hint: 'Search your vault',
                        prefixIcon: Icons.search_rounded,
                        textInputAction: TextInputAction.search,
                        suffix: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: _query.clear,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: query.isEmpty
                    ? const _Idle()
                    : _Results(query: query, results: results),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Before typing: what can be found, and Obsidia for everything else.
class _Idle extends StatelessWidget {
  const _Idle();

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xxl,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: const [
        EmptyState(
          compact: true,
          icon: Icons.manage_search_rounded,
          color: AppColors.ink,
          title: 'Search everything',
          message:
              'Links, logins, notes, cards, files, folders and photo '
              'captions, all at once. Passwords and card numbers are never '
              'searched.',
        ),
        SizedBox(height: AppSpacing.xl),
        AskObsidiaCard(),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.query, required this.results});

  final String query;
  final VaultSearchResults results;

  @override
  Widget build(BuildContext context) {
    final ask = AskObsidiaCard(question: query);

    if (results.isEmpty) {
      return ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xl,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          EmptyState(
            compact: true,
            icon: Icons.search_off_rounded,
            color: AppColors.ink,
            title: 'No matches',
            message: 'Nothing in your vault matches "$query".',
          ),
          const SizedBox(height: AppSpacing.xl),
          ask,
        ],
      );
    }

    final router = GoRouter.of(context);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        Text(
          '${results.total} ${results.total == 1 ? 'result' : 'results'}',
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.textMuted),
        ),
        ..._section('Links', [
          for (final link in results.links)
            SearchResultTile(
              leading: LetterAvatar(text: link.host),
              title: link.title,
              subtitle: link.host,
              query: query,
              onTap: () => LinkDetailsSheet.show(context, link),
            ),
        ]),
        ..._section('Logins', [
          for (final login in results.logins)
            SearchResultTile(
              leading: LetterAvatar(
                text: login.host.isEmpty ? login.title : login.host,
              ),
              title: login.title,
              subtitle: login.username.isEmpty ? login.host : login.username,
              query: query,
              onTap: () => PasswordDetailsSheet.show(context, login),
            ),
        ]),
        ..._section('Notes', [
          for (final note in results.notes)
            SearchResultTile(
              leading: SearchIconTile(
                icon: note.isSensitive
                    ? Icons.lock_rounded
                    : Icons.sticky_note_2_outlined,
                inverted: note.isSensitive,
              ),
              title: note.title,
              subtitle: note.isSensitive
                  ? 'Sensitive note'
                  : note.lines.firstOrNull ?? 'Empty note',
              query: query,
              onTap: () => router.push(AppRoutes.noteView(note.id!)),
            ),
        ]),
        ..._section('Wallet', [
          for (final card in results.cards)
            SearchResultTile(
              leading: SearchIconTile(
                icon: CardKindIcon.of(card.kind),
                inverted: true,
              ),
              title: card.title,
              subtitle: card.kind.label,
              query: query,
              onTap: () => router.push(AppRoutes.cardView(card.id!)),
            ),
        ]),
        ..._section('Files', [
          for (final file in results.files)
            SearchResultTile(
              leading: FileBadge(name: file.name),
              title: file.name,
              subtitle: file.note.isEmpty ? file.format.label : file.note,
              query: query,
              onTap: () => router.push(AppRoutes.fileView(file.id!)),
            ),
        ]),
        ..._section('Folders', [
          for (final folder in results.folders)
            SearchResultTile(
              leading: const SearchIconTile(icon: Icons.folder_rounded),
              title: folder.name,
              subtitle: 'Photo folder',
              query: query,
              onTap: () => router.go(AppRoutes.memoryFolder(folder.id!)),
            ),
        ]),
        ..._section('Photos', [
          for (final photo in results.photos)
            SearchResultTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox.square(
                  dimension: 46,
                  child: MemoryThumbnail(fileId: photo.fileId),
                ),
              ),
              title: photo.caption,
              subtitle: 'Photo',
              query: query,
              onTap: () => router.push(AppRoutes.memoryView(photo.id!)),
            ),
        ]),
        const SizedBox(height: AppSpacing.xl),
        ask,
      ],
    );
  }

  static List<Widget> _section(String title, List<Widget> tiles) {
    if (tiles.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.lg),
      SearchSectionLabel(title: title, count: tiles.length),
      const SizedBox(height: AppSpacing.sm),
      for (final tile in tiles) ...[tile, const SizedBox(height: 8)],
    ];
  }
}
