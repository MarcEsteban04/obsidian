import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/sheet_option_tile.dart';

enum QuickAddAction { link, memory, password, note, capsule, import }

/// Glass bottom sheet listing what can be added to the vault.
/// Pops with the chosen [QuickAddAction]; the caller carries it out.
class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({super.key});

  static Future<QuickAddAction?> show(BuildContext context) {
    return showAppSheet<QuickAddAction>(
      context,
      builder: (_) => const QuickAddSheet(),
    );
  }

  static const _options = [
    (
      action: QuickAddAction.link,
      icon: Icons.link_rounded,
      color: AppColors.ink,
      title: 'Link',
      subtitle: 'Save a URL with a note',
    ),
    (
      action: QuickAddAction.memory,
      icon: Icons.photo_library_rounded,
      color: AppColors.ink,
      title: 'Photos',
      subtitle: 'Keep memories somewhere safe',
    ),
    (
      action: QuickAddAction.password,
      icon: Icons.key_rounded,
      color: AppColors.ink,
      title: 'Password',
      subtitle: 'Store an account login',
    ),
    (
      action: QuickAddAction.note,
      icon: Icons.sticky_note_2_rounded,
      color: AppColors.ink,
      title: 'Note',
      subtitle: 'Codes, numbers and private details',
    ),
    (
      action: QuickAddAction.capsule,
      icon: Icons.hourglass_top_rounded,
      color: AppColors.ink,
      title: 'Time capsule',
      subtitle: 'Seal a memory until a future day',
    ),
    (
      action: QuickAddAction.import,
      icon: Icons.auto_awesome_rounded,
      color: AppColors.ink,
      title: 'Import a file',
      subtitle: 'Obsidia reads a text, PDF or image',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return AppSheet(
      children: [
        Text('Add to your vault', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'What would you like to keep safe?',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final option in _options) ...[
          SheetOptionTile(
            icon: option.icon,
            color: option.color,
            title: option.title,
            subtitle: option.subtitle,
            onTap: () => Navigator.pop(context, option.action),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
        ],
      ],
    );
  }
}
