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
    // On the ink panel: the active chip flips to white with ink text.
    final foreground = active ? AppColors.ink : AppColors.onInkMuted;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: active ? Colors.white : Colors.transparent,
            border: Border.all(
              color: active
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(pillar.icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 280),
                style: Theme.of(context).textTheme.labelLarge!
                    .copyWith(color: foreground),
                child: Text(pillar.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
