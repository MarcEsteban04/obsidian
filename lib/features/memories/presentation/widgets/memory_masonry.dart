import 'package:flutter/material.dart';

import '../../domain/memory_item.dart';
import 'memory_tile.dart';

/// Two-column masonry: each photo drops into whichever column is shorter,
/// so mixed portrait and landscape shots pack without gaps.
class MemoryMasonry extends StatelessWidget {
  const MemoryMasonry({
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

  static const gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final columns = [<MemoryItem>[], <MemoryItem>[]];
    final heights = [0.0, 0.0];
    for (final item in items) {
      final shorter = heights[0] <= heights[1] ? 0 : 1;
      columns[shorter].add(item);
      // Height relative to column width.
      heights[shorter] += 1 / MemoryTile.aspectOf(item);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap,
      children: [
        for (final column in columns)
          Expanded(
            child: Column(
              spacing: gap,
              children: [
                for (final item in column)
                  MemoryTile(
                    key: ValueKey(item.id),
                    item: item,
                    onTap: () => onTap(item),
                    onLongPress: onLongPress == null
                        ? null
                        : () => onLongPress!(item),
                    selected: selectedIds?.contains(item.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
