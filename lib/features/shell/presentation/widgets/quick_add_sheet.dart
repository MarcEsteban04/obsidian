import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_sheet.dart';
import '../../../../core/widgets/sheet_option_tile.dart';

enum QuickAddAction { link, memory, password }

/// Glass bottom sheet listing what can be added to the vault.
/// Pops with the chosen [QuickAddAction]; the caller carries it out.
class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({super.key});

  static Future<QuickAddAction?> show(BuildContext context) {
    return showGlassSheet<QuickAddAction>(
      context,
      builder: (_) => const QuickAddSheet(),
    );
  }

  static const _options = [
    (
      action: QuickAddAction.link,
      icon: Icons.link_rounded,
      color: AppColors.links,
      title: 'Link',
      subtitle: 'Save a URL with a note',
    ),
    (
      action: QuickAddAction.memory,
      icon: Icons.photo_library_rounded,
      color: AppColors.memories,
      title: 'Memory',
      subtitle: 'Keep photos somewhere safe',
    ),
    (
      action: QuickAddAction.password,
      icon: Icons.key_rounded,
      color: AppColors.passwords,
      title: 'Password',
      subtitle: 'Store an account login',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return GlassSheet(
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
