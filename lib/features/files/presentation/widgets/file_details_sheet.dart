import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/vault_file.dart';

/// Renames a file and edits its note. Pops with both, or null.
class FileDetailsSheet extends StatefulWidget {
  const FileDetailsSheet({super.key, required this.file});

  final VaultFile file;

  static Future<({String name, String note})?> show(
    BuildContext context,
    VaultFile file,
  ) {
    return showAppSheet(context, builder: (_) => FileDetailsSheet(file: file));
  }

  @override
  State<FileDetailsSheet> createState() => _FileDetailsSheetState();
}

class _FileDetailsSheetState extends State<FileDetailsSheet> {
  late final _name = TextEditingController(text: widget.file.baseName);
  late final _note = TextEditingController(text: widget.file.note);

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, (name: _name.text, note: _note.text));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ext = widget.file.extension;

    return AppSheet(
      children: [
        Text('File details', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          ext.isEmpty
              ? 'Rename it, or note why it matters.'
              : 'Rename it, or note why it matters. It stays a .$ext file.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        const FieldLabel('Name'),
        AppTextField(
          controller: _name,
          prefixIcon: Icons.title_rounded,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        const FieldLabel('Note', optional: true),
        AppTextField(
          controller: _note,
          hint: 'e.g. Signed copy, renews every March',
          prefixIcon: Icons.notes_rounded,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        PrimaryButton(
          label: 'Save details',
          icon: Icons.check_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}
