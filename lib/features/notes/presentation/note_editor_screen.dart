import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/notes_controller.dart';
import '../domain/note_item.dart';

/// Write a note, or edit one when [noteId] is given.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.noteId});

  final int? noteId;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final NoteItem? _existing = widget.noteId == null
      ? null
      : ref.read(notesControllerProvider.notifier).byId(widget.noteId!);

  late final _title = TextEditingController(text: _existing?.title);
  late final _body = TextEditingController(text: _existing?.body);
  late bool _sensitive = _existing?.isSensitive ?? false;
  late bool _favorite = _existing?.isFavorite ?? false;
  bool _saving = false;

  bool get _isEdit => _existing != null;
  bool get _valid =>
      _title.text.trim().isNotEmpty || _body.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _body]) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final saved = await ref
        .read(notesControllerProvider.notifier)
        .save(
          existing: _existing,
          title: _title.text,
          body: _body.text,
          isSensitive: _sensitive,
          isFavorite: _favorite,
        );
    if (!mounted) return;

    if (_isEdit) {
      router.pop();
      showVaultSnackBar(messenger, 'Changes saved');
    } else {
      // Land on the list with the new note open on top.
      router.go(AppRoutes.notes);
      router.push(AppRoutes.noteView(saved.id!));
      showVaultSnackBar(messenger, 'Note saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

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
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit note' : 'New note',
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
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
                    const FieldLabel('Title', optional: true),
                    AppTextField(
                      controller: _title,
                      autofocus: !_isEdit,
                      hint: 'Defaults to the first line',
                      prefixIcon: Icons.title_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Note'),
                    AppTextField(
                      controller: _body,
                      hint:
                          'One thing per line, so each can be copied\n'
                          'e.g. a recovery code, a serial number…',
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      minLines: 8,
                      maxLines: 16,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    SwitchRow(
                      icon: Icons.lock_open_rounded,
                      activeIcon: Icons.lock_rounded,
                      title: 'Sensitive',
                      subtitle: 'Hide the contents until you reveal them',
                      value: _sensitive,
                      onChanged: (value) => setState(() => _sensitive = value),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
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
                child: PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Save note',
                  icon: Icons.check_rounded,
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
