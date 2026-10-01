import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';

/// Names a new folder, or renames one. Pops with the name, or null.
class FolderNameSheet extends StatefulWidget {
  const FolderNameSheet({super.key, this.initial = ''});

  final String initial;

  static Future<String?> show(BuildContext context, {String initial = ''}) {
    return showAppSheet<String>(
      context,
      builder: (_) => FolderNameSheet(initial: initial),
    );
  }

  @override
  State<FolderNameSheet> createState() => _FolderNameSheetState();
}

class _FolderNameSheetState extends State<FolderNameSheet> {
  late final _controller = TextEditingController(text: widget.initial)
    ..addListener(() => setState(() {}));

  bool get _isRename => widget.initial.isNotEmpty;
  bool get _valid => _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return AppSheet(
      children: [
        Text(
          _isRename ? 'Rename folder' : 'New folder',
          style: text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _isRename
              ? 'Give this folder a new name.'
              : 'Group photos by trip, person or moment.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        AppTextField(
          controller: _controller,
          autofocus: true,
          hint: 'e.g. Japan 2026, Family, Pets',
          prefixIcon: Icons.folder_outlined,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_valid) _save();
          },
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        PrimaryButton(
          label: _isRename ? 'Save name' : 'Create folder',
          icon: Icons.check_rounded,
          onPressed: _valid ? _save : null,
        ),
      ],
    );
  }
}
