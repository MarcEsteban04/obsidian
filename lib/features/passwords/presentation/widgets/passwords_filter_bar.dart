import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/filter_pill.dart';

enum PasswordFilter { all, favorites, attention }

/// "All" / "Favorites" / "Needs attention" pills with live counts.
class PasswordsFilterBar extends StatelessWidget {
  const PasswordsFilterBar({
    super.key,
    required this.filter,
    required this.allCount,
    required this.favoriteCount,
    required this.attentionCount,
    required this.onChanged,
  });

  final PasswordFilter filter;
  final int allCount;
  final int favoriteCount;
  final int attentionCount;
  final ValueChanged<PasswordFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: 8,
        children: [
          FilterPill(
            label: 'All',
            count: allCount,
            active: filter == PasswordFilter.all,
            color: AppColors.passwords,
            onTap: () => onChanged(PasswordFilter.all),
          ),
          FilterPill(
            label: 'Favorites',
            icon: Icons.star_rounded,
            count: favoriteCount,
            active: filter == PasswordFilter.favorites,
            color: AppColors.favorite,
            onTap: () => onChanged(PasswordFilter.favorites),
          ),
          FilterPill(
            label: 'Needs attention',
            icon: Icons.gpp_maybe_rounded,
            count: attentionCount,
            active: filter == PasswordFilter.attention,
            color: AppColors.danger,
            onTap: () => onChanged(PasswordFilter.attention),
          ),
        ],
      ),
    );
  }
}
