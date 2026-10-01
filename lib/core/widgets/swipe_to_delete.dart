import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Swipe a list card left to delete it. [confirm] asks first; if it says
/// no, the card springs back. Pair [onDelete] with an undo.
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({
    super.key,
    required this.itemKey,
    required this.confirm,
    required this.onDelete,
    required this.child,
  });

  /// Stable identity of the item, e.g. its database id.
  final Key itemKey;
  final Future<bool> Function() confirm;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: itemKey,
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirm(),
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.danger.withValues(alpha: 0.14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: AppColors.danger),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          ],
        ),
      ),
      child: child,
    );
  }
}
