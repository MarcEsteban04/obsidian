import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_date.dart';
import '../../domain/memory_item.dart';
import 'memory_masonry.dart';

/// Newest-first photos as month sections, each a masonry grid.
class MemoryTimeline extends StatelessWidget {
  const MemoryTimeline({
    super.key,
    required this.items,
    required this.onTap,
    this.onLongPress,
    this.selectedIds,
  });

  final List<MemoryItem> items;
  final ValueChanged<MemoryItem> onTap;
  final ValueChanged<MemoryItem>? onLongPress;

  /// Picked photos while selecting; null outside selection mode.
  final Set<int>? selectedIds;

  /// Consecutive runs of the (newest-first) list that share a month.
  static List<(String, List<MemoryItem>)> _byMonth(List<MemoryItem> items) {
    final groups = <(String, List<MemoryItem>)>[];
    for (final item in items) {
      final label = RelativeDate.monthYear(item.createdAt);
      if (groups.isEmpty || groups.last.$1 != label) {
        groups.add((label, []));
      }
      groups.last.$2.add(item);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (month, group) in _byMonth(items)) ...[
          Row(
            children: [
              Text(
                month,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '${group.length}',
                style: text.labelLarge?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MemoryMasonry(
            items: group,
            onTap: onTap,
            onLongPress: onLongPress,
            selectedIds: selectedIds,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ],
    );
  }
}
