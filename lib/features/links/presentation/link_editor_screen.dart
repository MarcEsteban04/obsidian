import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/aurora_background.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/glass_text_field.dart';
import '../../../core/widgets/glow_button.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/links_controller.dart';
import '../domain/link_item.dart';
import 'link_actions.dart';
import 'widgets/link_avatar.dart';

/// Create a link, or edit one when [linkId] is given.
class LinkEditorScreen extends ConsumerStatefulWidget {
  const LinkEditorScreen({super.key, this.linkId});

  final int? linkId;

  @override
  ConsumerState<LinkEditorScreen> createState() => _LinkEditorScreenState();
}

class _LinkEditorScreenState extends ConsumerState<LinkEditorScreen> {
  late final LinkItem? _existing = widget.linkId == null
      ? null
      : ref.read(linksControllerProvider.notifier).byId(widget.linkId!);

  late final _url = TextEditingController(text: _existing?.url);
  late final _title = TextEditingController(text: _existing?.title);
  late final _note = TextEditingController(text: _existing?.note);
  late bool _favorite = _existing?.isFavorite ?? false;

  /// Only complain about the URL once the user has moved past it.
  bool _urlTouched = false;
  bool _saving = false;

  bool get _isEdit => _existing != null;
  bool get _valid => UrlUtils.isValid(_url.text);

  @override
  void initState() {
    super.initState();
    for (final c in [_url, _title, _note]) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final c in [_url, _title, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  String? get _urlError {
    final value = _url.text.trim();
    if (!_urlTouched || value.isEmpty || _valid) return null;
    return "That doesn't look like a web address";
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = data?.text?.trim() ?? '';
    if (pasted.isEmpty) return;
    HapticFeedback.selectionClick();
    _url.value = TextEditingValue(
      text: pasted,
      selection: TextSelection.collapsed(offset: pasted.length),
    );
    setState(() => _urlTouched = true);
  }

  Future<void> _save() async {
    // Close the keyboard first so it does not linger on the next screen.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    await ref
        .read(linksControllerProvider.notifier)
        .save(
          existing: _existing,
          url: _url.text,
          title: _title.text,
          note: _note.text,
          isFavorite: _favorite,
        );
    if (!mounted) return;

    if (_isEdit) {
      router.pop();
      showVaultSnackBar(messenger, 'Changes saved');
    } else {
      // Land on the Links tab so the new link is right there.
      router.go(AppRoutes.links);
      showVaultSnackBar(messenger, 'Link saved');
    }
  }

  void _delete() {
    LinkActions.delete(context, ref, _existing!);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final normalized = UrlUtils.normalize(_url.text);
    final host = _valid ? UrlUtils.hostOf(normalized) : '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AuroraBackground(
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
                  children: [
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit link' : 'New link',
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_isEdit)
                      GlassIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete link',
                        onPressed: _delete,
                      )
                    else
                      const SizedBox(width: 46),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: [
                    _Preview(
                      host: host,
                      title: _title.text.trim().isEmpty
                          ? host
                          : _title.text.trim(),
                      favorite: _favorite,
                    ),
                    const SizedBox(height: AppSpacing.xl + 4),
                    const _Label('Address'),
                    Focus(
                      onFocusChange: (focused) {
                        if (!focused) setState(() => _urlTouched = true);
                      },
                      child: GlassTextField(
                        controller: _url,
                        autofocus: !_isEdit,
                        hint: 'example.com/article',
                        prefixIcon: Icons.link_rounded,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        errorText: _urlError,
                        suffix: _url.text.isEmpty
                            ? _PasteChip(onTap: _paste)
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const _Label('Title', optional: true),
                    GlassTextField(
                      controller: _title,
                      hint: host.isEmpty ? 'Defaults to the site name' : host,
                      prefixIcon: Icons.title_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const _Label('Note', optional: true),
                    GlassTextField(
                      controller: _note,
                      hint: 'Why is this worth keeping?',
                      prefixIcon: Icons.notes_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 6,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    _FavoriteToggle(
                      value: _favorite,
                      onChanged: (value) => setState(() => _favorite = value),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: GlowButton(
                  label: _isEdit ? 'Save changes' : 'Save link',
                  icon: Icons.check_rounded,
                  glow: false,
                  onPressed: _valid && !_saving ? _save : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live preview of how the link will look in the list.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.host,
    required this.title,
    required this.favorite,
  });

  final String host;
  final String title;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final empty = host.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.links.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(color: AppColors.links.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          LinkAvatar(host: host, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empty ? 'Your next link' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: empty ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  empty ? 'Paste or type an address below' : host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: empty ? AppColors.textMuted : AppColors.links,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          AnimatedOpacity(
            opacity: favorite ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.star_rounded, color: AppColors.favorite),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.optional = false});

  final String text;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(
            text,
            style: theme.labelLarge?.copyWith(color: AppColors.textSecondary),
          ),
          if (optional) ...[
            const SizedBox(width: 6),
            Text(
              'Optional',
              style: theme.labelSmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _PasteChip extends StatelessWidget {
  const _PasteChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.links.withValues(alpha: 0.14),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.content_paste_rounded,
                size: 15,
                color: AppColors.links,
              ),
              const SizedBox(width: 5),
              Text(
                'Paste',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: AppColors.links),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteToggle extends StatelessWidget {
  const _FavoriteToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(
            value ? Icons.star_rounded : Icons.star_outline_rounded,
            color: value ? AppColors.favorite : AppColors.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Favorite',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Keep it in your Favorites filter',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
