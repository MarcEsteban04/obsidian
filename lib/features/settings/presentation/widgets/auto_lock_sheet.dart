import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../auth/application/auto_lock_options.dart';

/// Picks how long the vault may sit in the background. Pops with the
/// chosen duration.
class AutoLockSheet extends StatelessWidget {
  const AutoLockSheet({super.key, required this.current});

  final Duration current;

  static Future<Duration?> show(BuildContext context, Duration current) {
    return showAppSheet<Duration>(
      context,
      builder: (_) => AutoLockSheet(current: current),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return AppSheet(
      children: [
        Text('Auto-lock', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'How long the vault stays open after you leave the app.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        for (final option in AutoLockOptions.values) ...[
          _Option(
            label: AutoLockOptions.label(option),
            caption: option == Duration.zero ? 'Most secure' : null,
            selected: option == current,
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context, option);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
  });

  final String label;
  final String? caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: selected ? AppColors.background : AppColors.surface,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.surface,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (caption != null)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(
                    caption!,
                    style: text.labelMedium?.copyWith(color: AppColors.success),
                  ),
                ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.ink : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
