import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/copy_icon_button.dart';
import '../../../core/widgets/favorite_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/notes_controller.dart';
import '../domain/note_item.dart';
import 'note_actions.dart';

/// Reads a note line by line, each with its own copy button. Sensitive
/// notes stay blurred until revealed, and blur again after [revealFor].
class NoteViewScreen extends ConsumerStatefulWidget {
  const NoteViewScreen({super.key, required this.noteId});

  final int noteId;

  static const revealFor = Duration(seconds: 60);

  @override
  ConsumerState<NoteViewScreen> createState() => _NoteViewScreenState();
}

class _NoteViewScreenState extends ConsumerState<NoteViewScreen> {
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
      _hideTimer = Timer(NoteViewScreen.revealFor, () {
        if (mounted) setState(() => _revealed = false);
      });
    }
  }

  void _delete(NoteItem note) {
    NoteActions.delete(context, ref, note);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final note = ref
        .watch(notesControllerProvider)
        .value
        ?.where((n) => n.id == widget.noteId)
        .firstOrNull;
    if (note == null) {
      return const AppBackground(child: SizedBox.expand());
    }

    final hidden = note.isSensitive && !_revealed;
    final lines = note.lines;
    final messenger = ScaffoldMessenger.of(context);
    final edited = note.updatedAt.difference(note.createdAt).inSeconds > 1;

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
                  spacing: AppSpacing.sm,
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit note',
                      onPressed: () =>
                          context.push(AppRoutes.noteEdit(note.id!)),
                    ),
                    CircleIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete note',
                      onPressed: () => _delete(note),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            note.title,
                            style: text.headlineMedium?.copyWith(
                              fontSize: 30,
                              height: 1.15,
                            ),
                          ),
                        ),
                        FavoriteButton(
                          size: 28,
                          isFavorite: note.isFavorite,
                          onPressed: () => ref
                              .read(notesControllerProvider.notifier)
                              .toggleFavorite(note),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (note.isSensitive) const _Tag('Sensitive'),
                        Text(
                          [
                            '${lines.length} '
                                '${lines.length == 1 ? 'line' : 'lines'}',
                            edited
                                ? 'edited ${RelativeDate.format(note.updatedAt)}'
                                : 'saved ${RelativeDate.format(note.createdAt)}',
                          ].join(' · '),
                          style: text.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (lines.isEmpty)
                      Text(
                        'This note is empty.',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      _Lines(
                        lines: lines,
                        hidden: hidden,
                        onReveal: _toggleReveal,
                        onCopy: (line) => NoteActions.copy(
                          messenger,
                          line,
                          label: 'Line copied',
                        ),
                      ),
                    if (note.isSensitive && !hidden) ...[
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: TextButton.icon(
                          onPressed: _toggleReveal,
                          icon: const Icon(
                            Icons.visibility_off_outlined,
                            size: 18,
                          ),
                          label: const Text('Hide again'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (lines.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  child: PrimaryButton(
                    label: hidden ? 'Reveal note' : 'Copy whole note',
                    icon: hidden
                        ? Icons.visibility_outlined
                        : Icons.copy_all_rounded,
                    onPressed: hidden
                        ? _toggleReveal
                        : () => NoteActions.copy(
                            messenger,
                            note.body,
                            label: 'Note copied',
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The note's lines in one panel, blurred while [hidden].
class _Lines extends StatelessWidget {
  const _Lines({
    required this.lines,
    required this.hidden,
    required this.onReveal,
    required this.onCopy,
  });

  final List<String> lines;
  final bool hidden;
  final VoidCallback onReveal;
  final Future<void> Function(String line) onCopy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(22);

    final panel = Container(
      decoration: BoxDecoration(borderRadius: radius, color: AppColors.surface),
      child: Column(
        children: [
          for (final (i, line) in lines.indexed) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.border,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      line,
                      style: text.bodyLarge?.copyWith(
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        // Codes and numbers line up column by column.
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  CopyIconButton(
                    tooltip: 'Copy line',
                    onCopy: () => onCopy(line),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (!hidden) return panel;

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          // Blurred and inert, so nothing can be read or copied.
          IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
              child: panel,
            ),
          ),
          Positioned.fill(
            child: Material(
              color: AppColors.background.withValues(alpha: 0.35),
              child: InkWell(
                onTap: onReveal,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.ink,
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          color: AppColors.onInk,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Sensitive note',
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Tap to reveal for a minute',
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: AppColors.ink,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const Icon(Icons.lock_rounded, size: 11, color: AppColors.onInk),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.onInk, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
