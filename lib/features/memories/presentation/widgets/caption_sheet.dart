import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_sheet.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/glow_button.dart';

/// Edits a memory's caption. Pops with the new caption, or null.
class CaptionSheet extends StatefulWidget {
  const CaptionSheet({super.key, required this.initial});

  final String initial;

  static Future<String?> show(BuildContext context, String initial) {
    return showGlassSheet<String>(
      context,
      builder: (_) => CaptionSheet(initial: initial),
    );
  }

  @override
  State<CaptionSheet> createState() => _CaptionSheetState();
}

class _CaptionSheetState extends State<CaptionSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _controller.text);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return GlassSheet(
      children: [
        Text('Caption', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'A few words to remember this moment by.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        GlassTextField(
          controller: _controller,
          autofocus: true,
          hint: 'Sunset at the lake, summer 2026',
          prefixIcon: Icons.notes_rounded,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        GlowButton(
          label: 'Save caption',
          icon: Icons.check_rounded,
          glow: false,
          onPressed: _save,
        ),
      ],
    );
  }
}
