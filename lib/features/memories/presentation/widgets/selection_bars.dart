import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import '../../../../core/widgets/pressable.dart';

/// "3 selected" title row with close and select-all.
class SelectionHeader extends StatelessWidget {
  const SelectionHeader({
    super.key,
    required this.count,
    required this.allSelected,
    required this.onClose,
    required this.onToggleAll,
  });

  final int count;
  final bool allSelected;
  final VoidCallback onClose;
  final VoidCallback onToggleAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.close_rounded,
          tooltip: 'Cancel selection',
          onPressed: onClose,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              '$count selected',
              key: ValueKey(count),
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        TextButton(
          onPressed: onToggleAll,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.ink,
            textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          child: Text(allSelected ? 'Select none' : 'Select all'),
        ),
      ],
    );
  }
}

/// Ink bar with what you can do to the selected photos. Slides up into the
/// spot the floating nav leaves while selecting.
class SelectionActionBar extends StatelessWidget {
  const SelectionActionBar({
    super.key,
    required this.visible,
    required this.enabled,
    required this.allFavorite,
    required this.onMove,
    required this.onFavorite,
    required this.onSave,
    required this.onDelete,
  });

  final bool visible;

  /// False while nothing is picked: the bar shows, its actions rest.
  final bool enabled;

  /// Every picked photo is starred already, so the star action un-stars.
  final bool allFavorite;
  final VoidCallback onMove;
  final VoidCallback onFavorite;
  final VoidCallback onSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 1.6),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              gradient: AppColors.inkGradient,
            ),
            child: AnimatedOpacity(
              opacity: enabled ? 1 : 0.4,
              duration: const Duration(milliseconds: 160),
              child: IgnorePointer(
                ignoring: !enabled,
                child: Row(
                  children: [
                    _Action(
                      icon: Icons.drive_file_move_outlined,
                      label: 'Move',
                      onTap: onMove,
                    ),
                    _Action(
                      icon: allFavorite
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      label: allFavorite ? 'Unstar' : 'Favorite',
                      onTap: onFavorite,
                    ),
                    _Action(
                      icon: Icons.download_rounded,
                      label: 'Save',
                      onTap: onSave,
                    ),
                    _Action(
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      color: AppColors.danger,
                      onTap: onDelete,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.onInk,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Pressable(
          onTap: onTap,
          child: SizedBox(
            height: 72,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(icon, color: color, size: 23),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
