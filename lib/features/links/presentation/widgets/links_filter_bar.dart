import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

enum LinkFilter { all, favorites }

/// "All" / "Favorites" pills with live counts.
class LinksFilterBar extends StatelessWidget {
  const LinksFilterBar({
    super.key,
    required this.filter,
    required this.allCount,
    required this.favoriteCount,
    required this.onChanged,
  });

  final LinkFilter filter;
  final int allCount;
  final int favoriteCount;
  final ValueChanged<LinkFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        _FilterPill(
          label: 'All',
          count: allCount,
          active: filter == LinkFilter.all,
          color: AppColors.links,
          onTap: () => onChanged(LinkFilter.all),
        ),
        _FilterPill(
          label: 'Favorites',
          icon: Icons.star_rounded,
          count: favoriteCount,
          active: filter == LinkFilter.favorites,
          color: AppColors.favorite,
          onTap: () => onChanged(LinkFilter.favorites),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.active,
    required this.color,
    required this.onTap,
    this.icon,
  });

  final String label;
  final int count;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: active
                ? color.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: active
                  ? color.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: active ? color : AppColors.textSecondary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: text.labelLarge?.copyWith(
                  color: active
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  color: active
                      ? color.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.06),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: text.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: active ? color : AppColors.textMuted,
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
