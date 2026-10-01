import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/filter_pill.dart';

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
        FilterPill(
          label: 'All',
          count: allCount,
          active: filter == LinkFilter.all,
          color: AppColors.links,
          onTap: () => onChanged(LinkFilter.all),
        ),
        FilterPill(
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
