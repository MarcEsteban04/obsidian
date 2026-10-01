import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/aurora_background.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/glass_text_field.dart';
import '../../../core/widgets/glow_button.dart';
import '../../../core/widgets/letter_avatar.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/passwords_controller.dart';
import '../domain/password_entry.dart';
import 'password_actions.dart';
import 'widgets/password_generator_sheet.dart';
import '../../../core/widgets/strength_meter.dart';

/// Create a login, or edit one when [entryId] is given.
class PasswordEditorScreen extends ConsumerStatefulWidget {
  const PasswordEditorScreen({super.key, this.entryId});

  final int? entryId;

  @override
  ConsumerState<PasswordEditorScreen> createState() =>
      _PasswordEditorScreenState();
}

class _PasswordEditorScreenState extends ConsumerState<PasswordEditorScreen> {
  late final PasswordEntry? _existing = widget.entryId == null
      ? null
      : ref.read(passwordsControllerProvider.notifier).byId(widget.entryId!);

  late final _title = TextEditingController(text: _existing?.title);
  late final _username = TextEditingController(text: _existing?.username);
  late final _password = TextEditingController(text: _existing?.password);
  late final _website = TextEditingController(text: _existing?.website);
  late final _note = TextEditingController(text: _existing?.note);
  late bool _favorite = _existing?.isFavorite ?? false;

  bool _obscured = true;
  bool _websiteTouched = false;
  bool _saving = false;

  List<TextEditingController> get _controllers => [
    _title,
    _username,
    _password,
    _website,
    _note,
  ];

  bool get _isEdit => _existing != null;

  bool get _websiteValid =>
      _website.text.trim().isEmpty || UrlUtils.isValid(_website.text);

  bool get _valid =>
      _title.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      _websiteValid;

  @override
  void initState() {
    super.initState();
    for (final c in _controllers) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _generate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final generated = await PasswordGeneratorSheet.show(context);
    if (generated == null || !mounted) return;
    _password.text = generated;
    // Show what was generated so it can be checked at a glance.
    setState(() => _obscured = false);
  }

  Future<void> _save() async {
    // Close the keyboard first so it does not linger on the next screen.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    await ref
        .read(passwordsControllerProvider.notifier)
        .save(
          existing: _existing,
          title: _title.text,
          username: _username.text,
          password: _password.text,
          website: _website.text,
          note: _note.text,
          isFavorite: _favorite,
        );
    if (!mounted) return;

    if (_isEdit) {
      router.pop();
      showVaultSnackBar(messenger, 'Changes saved');
    } else {
      // Land on the Passwords tab so the new login is right there.
      router.go(AppRoutes.passwords);
      showVaultSnackBar(messenger, 'Password saved');
    }
  }

  void _delete() {
    PasswordActions.delete(context, ref, _existing!);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final websiteError = _websiteTouched && !_websiteValid
        ? "That doesn't look like a web address"
        : null;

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
                        _isEdit ? 'Edit password' : 'New password',
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_isEdit)
                      GlassIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete password',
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
                      title: _title.text.trim(),
                      subtitle: _username.text.trim().isNotEmpty
                          ? _username.text.trim()
                          : UrlUtils.isValid(_website.text)
                          ? UrlUtils.hostOf(UrlUtils.normalize(_website.text))
                          : '',
                      favorite: _favorite,
                    ),
                    const SizedBox(height: AppSpacing.xl + 4),
                    const FieldLabel('Name'),
                    GlassTextField(
                      controller: _title,
                      autofocus: !_isEdit,
                      hint: 'e.g. Netflix, Gmail, Bank',
                      prefixIcon: Icons.label_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Username or email', optional: true),
                    GlassTextField(
                      controller: _username,
                      hint: 'you@example.com',
                      prefixIcon: Icons.person_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Password'),
                    GlassTextField(
                      controller: _password,
                      secret: true,
                      obscured: _obscured,
                      hint: 'Your password',
                      prefixIcon: Icons.key_rounded,
                      keyboardType: TextInputType.visiblePassword,
                      textInputAction: TextInputAction.next,
                      suffix: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: _obscured
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _obscured = !_obscured);
                            },
                            icon: Icon(
                              _obscured
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          _GenerateChip(onTap: _generate),
                        ],
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      child: _password.text.isEmpty
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                              child: StrengthMeter(password: _password.text),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Website', optional: true),
                    Focus(
                      onFocusChange: (focused) {
                        if (!focused) setState(() => _websiteTouched = true);
                      },
                      child: GlassTextField(
                        controller: _website,
                        hint: 'netflix.com',
                        prefixIcon: Icons.public_rounded,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        errorText: websiteError,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Note', optional: true),
                    GlassTextField(
                      controller: _note,
                      hint: 'Recovery codes, security questions, PIN hints…',
                      prefixIcon: Icons.notes_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 6,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    FavoriteToggle(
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
                  label: _isEdit ? 'Save changes' : 'Save password',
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

/// Live preview of how the login will look in the list.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.title,
    required this.subtitle,
    required this.favorite,
  });

  final String title;
  final String subtitle;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final empty = title.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.passwords.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(color: AppColors.passwords.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          LetterAvatar(text: title, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empty ? 'Your next login' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: empty ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle.isNotEmpty
                      ? subtitle
                      : empty
                      ? 'Name it below to get started'
                      : 'Add a username or website',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: subtitle.isEmpty
                        ? AppColors.textMuted
                        : AppColors.passwords,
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

class _GenerateChip extends StatelessWidget {
  const _GenerateChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.passwords.withValues(alpha: 0.16),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 15,
                color: AppColors.passwords,
              ),
              const SizedBox(width: 5),
              Text(
                'Generate',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: AppColors.passwords),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
