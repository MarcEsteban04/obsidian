import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../vault_pillars.dart';

/// Row of pillar chips; the active one lights up in its own colour.
class PillarChips extends StatelessWidget {
  const PillarChips({
    super.key,
    required this.activeIndex,
    required this.onSelected,
  });

  final int activeIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // One row always; scales down rather than wrapping on narrow screens.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        spacing: 8,
        children: [
          for (final (i, pillar) in vaultPillars.indexed)
            _PillarChip(
              pillar: pillar,
              active: i == activeIndex,
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(i);
              },
            ),
        ],
      ),
    );
  }
}

class _PillarChip extends StatelessWidget {
  const _PillarChip({
    required this.pillar,
    required this.active,
    required this.onTap,
  });

  final VaultPillar pillar;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = pillar.color;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: active
                ? color.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: active
                  ? color.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: active ? 0.3 : 0),
                blurRadius: 18,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                pillar.icon,
                size: 16,
                color: active ? color : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 320),
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: active
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
                child: Text(pillar.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
