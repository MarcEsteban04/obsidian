import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Selectable filter pill with an optional icon and live count badge.
/// Active pills turn solid ink, or solid [color] when a status colour is
/// given (e.g. red for "Needs attention").
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.color = AppColors.ink,
    this.count,
    this.icon,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  final int? count;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final foreground = active ? AppColors.onInk : AppColors.ink;

    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.fromLTRB(14, 9, count == null ? 14 : 9, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: active ? color : AppColors.background,
            border: Border.all(color: active ? color : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 5),
              ],
              Text(label, style: text.labelLarge?.copyWith(color: foreground)),
              if (count != null) ...[
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    color: active
                        ? Colors.white.withValues(alpha: 0.2)
                        : AppColors.surface,
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: active ? AppColors.onInk : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
