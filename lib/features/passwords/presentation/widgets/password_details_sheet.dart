import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/copy_icon_button.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/letter_avatar.dart';
import '../../../../core/widgets/square_action_button.dart';
import '../../application/password_health.dart';
import '../../application/passwords_controller.dart';
import '../../domain/password_entry.dart';
import '../password_actions.dart';
import 'colored_password.dart';
import '../../../../core/widgets/strength_meter.dart';

/// Glass sheet with a login's details. The password stays masked until
/// revealed, and hides itself again after [revealFor].
class PasswordDetailsSheet extends ConsumerStatefulWidget {
  const PasswordDetailsSheet({super.key, required this.entryId});

  final int entryId;

  static const revealFor = Duration(seconds: 30);

  static Future<void> show(BuildContext context, PasswordEntry entry) {
    return showAppSheet<void>(
      context,
      builder: (_) => PasswordDetailsSheet(entryId: entry.id!),
    );
  }

  @override
  ConsumerState<PasswordDetailsSheet> createState() =>
      _PasswordDetailsSheetState();
}

class _PasswordDetailsSheetState extends ConsumerState<PasswordDetailsSheet> {
  bool _revealed = false;
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _toggleReveal() {
    HapticFeedback.selectionClick();
    _hideTimer?.cancel();
    setState(() => _revealed = !_revealed);
    if (_revealed) {
      _hideTimer = Timer(PasswordDetailsSheet.revealFor, () {
        if (mounted) setState(() => _revealed = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Watch the list so favourite toggles reflect here immediately.
    final entry = ref
        .watch(passwordsControllerProvider)
        .value
        ?.where((e) => e.id == widget.entryId)
        .firstOrNull;
    if (entry == null) return const SizedBox.shrink();

    final reusedWith = ref.watch(passwordHealthProvider).reuseCounts[entry.id];
    final subtitle = entry.host.isNotEmpty ? entry.host : entry.username;

    return AppSheet(
      children: [
        Row(
          children: [
            LetterAvatar(text: entry.title, size: 56),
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
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            FavoriteButton(
              size: 28,
              isFavorite: entry.isFavorite,
              onPressed: () => ref
                  .read(passwordsControllerProvider.notifier)
                  .toggleFavorite(entry),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        _FieldGroup(
          children: [
            if (entry.username.isNotEmpty)
              _FieldRow(
                label: 'Username',
                value: Text(entry.username, style: text.bodyLarge),
                actions: [
                  CopyIconButton(
                    tooltip: 'Copy username',
                    onCopy: () => PasswordActions.copyUsername(
                      context,
                      entry,
                      notify: false,
                    ),
                  ),
                ],
              ),
            _FieldRow(
              label: 'Password',
              value: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _revealed
                    ? ColoredPassword(
                        entry.password,
                        key: const ValueKey('shown'),
                      )
                    : Text(
                        '•' * math.min(entry.password.length, 16),
                        key: const ValueKey('hidden'),
                        style: text.bodyLarge?.copyWith(
                          fontFamily: AppTheme.monoFamily,
                          letterSpacing: 2,
                        ),
                      ),
              ),
              actions: [
                _RowAction(
                  icon: _revealed
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  tooltip: _revealed ? 'Hide password' : 'Show password',
                  onTap: _toggleReveal,
                ),
                CopyIconButton(
                  tooltip: 'Copy password',
                  onCopy: () => PasswordActions.copyPassword(
                    context,
                    entry,
                    notify: false,
                  ),
                ),
              ],
            ),
            if (entry.website.isNotEmpty)
              _FieldRow(
                label: 'Website',
                value: Text(
                  entry.host,
                  style: text.bodyLarge?.copyWith(color: AppColors.ink),
                ),
                actions: [
                  _RowAction(
                    icon: Icons.open_in_new_rounded,
                    tooltip: 'Open website',
                    onTap: () => PasswordActions.openWebsite(context, entry),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        StrengthMeter(password: entry.password),
        if (reusedWith != null) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 17,
                color: AppColors.danger,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Also used for $reusedWith other '
                  '${reusedWith == 1 ? 'login' : 'logins'}. '
                  'A unique password keeps one leak from opening the rest.',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.danger,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (entry.note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg + 4),
          const EyebrowText('Note'),
          const SizedBox(height: 6),
          Text(entry.note, style: text.bodyMedium?.copyWith(height: 1.5)),
        ],
        const SizedBox(height: AppSpacing.lg + 4),
        Text(
          'Saved ${RelativeDate.full(entry.createdAt)} · password changed '
          '${RelativeDate.inline(entry.passwordChangedAt)}',
          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Copy password',
                icon: Icons.copy_rounded,
                onPressed: () {
                  // Close first so the "copied" snackbar isn't hidden
                  // behind this sheet.
                  PasswordActions.copyPassword(context, entry);
                  Navigator.pop(context);
                },
              ),
            ),
            const SizedBox(width: 10),
            SquareActionButton(
              icon: Icons.edit_outlined,
              label: 'Edit',
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push(AppRoutes.passwordEdit(entry.id!));
              },
            ),
            const SizedBox(width: 10),
            SquareActionButton(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              color: AppColors.danger,
              onTap: () async {
                // The confirmation opens over this sheet; close both once
                // it is gone.
                if (await PasswordActions.delete(context, ref, entry) &&
                    context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Stacked rows inside one glass container, separated by hairlines.
class _FieldGroup extends StatelessWidget {
  const _FieldGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(indent: 14, endIndent: 14, height: 1),
            child,
          ],
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.actions,
  });

  final String label;
  final Widget value;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [EyebrowText(label), const SizedBox(height: 4), value],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      icon: Icon(icon, size: 20, color: AppColors.ink),
    );
  }
}
