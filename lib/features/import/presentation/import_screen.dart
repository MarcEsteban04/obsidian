import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/callout.dart';
import '../../../core/widgets/flow_scaffold.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../../assistant/data/ai_client.dart';
import '../../assistant/data/ai_providers.dart';
import '../../assistant/presentation/widgets/chat_message_view.dart';
import '../application/import_extractor.dart';
import '../application/import_saver.dart';
import '../data/document_reader.dart';
import '../domain/import_draft.dart';
import 'widgets/import_item_tile.dart';

enum _Phase { opening, confirm, reading, review, saving, failed }

/// Import a text file, PDF or image: read it on-device, let Obsidia pick
/// out links, logins and notes, then review what gets saved.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key, required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  _Phase _phase = _Phase.opening;
  ImportedDocument? _document;
  ImportDraft? _draft;
  String? _error;
  final _links = <int>{};
  final _logins = <int>{};
  final _notes = <int>{};
  bool _keepImage = false;

  ImportSaver get _saver => ref.read(importSaverProvider);

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final document = await DocumentReader.read(widget.name, widget.bytes);
      if (!mounted) return;
      setState(() {
        _document = document;
        _phase = _Phase.confirm;
      });
    } on UnreadableDocument catch (e) {
      _fail(e.message);
    }
  }

  Future<void> _read() async {
    setState(() => _phase = _Phase.reading);
    try {
      final draft = await ref.read(importExtractorProvider).extract(_document!);
      await _saver.ready();
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _draft = draft;
        // Everything new starts ticked; what's already saved does not.
        _links
          ..clear()
          ..addAll([
            for (final (i, l) in draft.links.indexed)
              if (!_saver.hasLink(l)) i,
          ]);
        _logins
          ..clear()
          ..addAll([
            for (final (i, l) in draft.logins.indexed)
              if (!_saver.hasLogin(l)) i,
          ]);
        _notes
          ..clear()
          ..addAll([
            for (final (i, n) in draft.notes.indexed)
              if (!_saver.hasNote(n)) i,
          ]);
        _keepImage = draft.isEmpty && _document!.original != null;
        _phase = _Phase.review;
      });
    } on AiUnavailable catch (e) {
      _fail(e.message);
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _error = message;
      _phase = _Phase.failed;
    });
  }

  int get _chosen =>
      _links.length + _logins.length + _notes.length + (_keepImage ? 1 : 0);

  Future<void> _save() async {
    setState(() => _phase = _Phase.saving);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final saved = await _saver.save(
      _draft!,
      ImportChoice(
        links: _links.toSet(),
        logins: _logins.toSet(),
        notes: _notes.toSet(),
      ),
      image: _keepImage ? _document!.original : null,
      imageName: widget.name,
    );
    if (!mounted) return;
    router.go(AppRoutes.home);
    showVaultSnackBar(
      messenger,
      'Saved $saved ${saved == 1 ? 'item' : 'items'} from ${widget.name}',
    );
  }

  void _toggle(Set<int> set, int i) {
    HapticFeedback.selectionClick();
    setState(() => set.contains(i) ? set.remove(i) : set.add(i));
  }

  @override
  Widget build(BuildContext context) {
    final busy = _phase == _Phase.reading || _phase == _Phase.saving;

    return FlowScaffold(
      title: 'Import',
      onClose: busy ? null : () => context.pop(),
      action: switch (_phase) {
        _Phase.confirm => PrimaryButton(
          label: 'Read with Obsidia',
          icon: Icons.auto_awesome_rounded,
          onPressed: _read,
        ),
        _Phase.review => PrimaryButton(
          label: _chosen == 0
              ? 'Nothing selected'
              : 'Save $_chosen ${_chosen == 1 ? 'item' : 'items'}',
          icon: Icons.check_rounded,
          onPressed: _chosen == 0 ? null : _save,
        ),
        _Phase.saving => const PrimaryButton(
          label: 'Saving…',
          icon: Icons.check_rounded,
          onPressed: null,
        ),
        _Phase.failed when _document != null => PrimaryButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          onPressed: _read,
        ),
        _ => null,
      },
      children: switch (_phase) {
        _Phase.opening => [_Working(title: 'Opening ${widget.name}…')],
        _Phase.confirm => _confirm(),
        _Phase.reading => [
          _Working(
            title: 'Reading ${widget.name}',
            message: _document!.images.isEmpty
                ? 'Looking for links, logins and notes…'
                : 'Looking at the picture for links, logins and notes…',
          ),
        ],
        _Phase.review || _Phase.saving => _review(),
        _Phase.failed => [
          FlowHero(
            icon: Icons.error_outline_rounded,
            color: AppColors.danger,
            title: "Couldn't import this",
            message: _error ?? 'Something went wrong.',
          ),
        ],
      },
    );
  }

  List<Widget> _confirm() {
    final doc = _document!;
    final usesVision = doc.images.isNotEmpty;
    final providers = [
      for (final p in AiProviders.configured)
        if (!usesVision || p.vision) p.name,
    ];

    return [
      _FileCard(document: doc),
      const SizedBox(height: AppSpacing.xl),
      Text(
        'Obsidia will read it and suggest what to save: links, logins and '
        'secure notes. You review everything before anything is saved.',
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: AppColors.textSecondary, height: 1.45),
      ),
      const SizedBox(height: AppSpacing.lg),
      Callout(
        icon: Icons.cloud_upload_outlined,
        color: AppColors.ink,
        text: providers.isEmpty
            ? 'No AI key that can read this is set up.'
            : 'To read it, the ${usesVision ? 'picture' : 'text'} is sent to '
                  '${providers.join(', then ')}. It may contain passwords; '
                  "they're only used to fill in your review.",
      ),
      if (doc.truncated) ...[
        const SizedBox(height: AppSpacing.sm),
        const Callout(
          icon: Icons.content_cut_rounded,
          color: AppColors.ink,
          text: "It's long, so only the first part will be read.",
        ),
      ],
    ];
  }

  List<Widget> _review() {
    final draft = _draft!;
    final text = Theme.of(context).textTheme;
    final image = _document!.original;

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const ObsidiaBadge(size: 36),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.isEmpty
                      ? 'Nothing to save here'
                      : 'Found ${draft.total} '
                            '${draft.total == 1 ? 'thing' : 'things'} to save',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (draft.summary.isNotEmpty)
                  Text(
                    draft.summary,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      ..._section('Logins', [
        for (final (i, login) in draft.logins.indexed)
          ImportItemTile(
            icon: Icons.key_rounded,
            title: login.title,
            lines: [
              login.username.isEmpty ? login.website : login.username,
              'Password ${'•' * 8}',
            ],
            selected: _logins.contains(i),
            duplicate: _saver.hasLogin(login),
            onToggle: () => _toggle(_logins, i),
          ),
      ]),
      ..._section('Links', [
        for (final (i, link) in draft.links.indexed)
          ImportItemTile(
            icon: Icons.link_rounded,
            title: link.title.isEmpty ? link.url : link.title,
            lines: [link.url, link.note],
            selected: _links.contains(i),
            duplicate: _saver.hasLink(link),
            onToggle: () => _toggle(_links, i),
          ),
      ]),
      ..._section('Notes', [
        for (final (i, note) in draft.notes.indexed)
          ImportItemTile(
            icon: Icons.sticky_note_2_outlined,
            title: note.title.isEmpty ? 'Imported note' : note.title,
            lines: note.body.split('\n').take(2).toList(),
            sensitive: note.sensitive,
            selected: _notes.contains(i),
            duplicate: _saver.hasNote(note),
            onToggle: () => _toggle(_notes, i),
          ),
      ]),
      if (image != null) ...[
        const SizedBox(height: AppSpacing.xl),
        SwitchRow(
          icon: Icons.photo_outlined,
          activeIcon: Icons.photo_rounded,
          title: 'Keep the image in Photos',
          subtitle: 'Encrypted, like the rest of your photos',
          value: _keepImage,
          onChanged: (on) => setState(() => _keepImage = on),
        ),
      ],
    ];
  }

  List<Widget> _section(String title, List<Widget> tiles) {
    if (tiles.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.xl),
      Text(
        '$title  ${tiles.length}',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (final tile in tiles) ...[tile, const SizedBox(height: 8)],
    ];
  }
}

/// The picked file: kind, name, size and pages.
class _FileCard extends StatelessWidget {
  const _FileCard({required this.document});

  final ImportedDocument document;

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, kind) = switch (document.kind) {
      DocumentKind.text => (Icons.description_outlined, 'Text'),
      DocumentKind.pdf => (Icons.picture_as_pdf_outlined, 'PDF'),
      DocumentKind.image => (Icons.image_outlined, 'Image'),
    };
    final pages = document.pageCount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: AppColors.surface,
      ),
      child: Row(
        children: [
          if (document.kind == DocumentKind.image)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                document.images.first,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: AppColors.ink,
              ),
              child: Icon(icon, color: AppColors.onInk, size: 26),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    kind,
                    if (pages != null)
                      '$pages ${pages == 1 ? 'page' : 'pages'}',
                    _size(document.sizeBytes),
                    if (document.kind == DocumentKind.pdf &&
                        document.images.isNotEmpty)
                      'scanned',
                  ].join(' · '),
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Obsidia at work: the badge with thinking dots.
class _Working extends StatelessWidget {
  const _Working({required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxxl),
      child: Column(
        children: [
          const ObsidiaBadge(size: 96),
          const SizedBox(height: AppSpacing.xl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const TypingDots(),
        ],
      ),
    );
  }
}
