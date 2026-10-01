import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Segmented progress bar: completed and current segments glow violet.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.current, required this.total});

  /// Zero-based index of the current step.
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of $total',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              width: i == current ? 28 : 14,
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                gradient: i <= current ? AppColors.accentGradient : null,
                color: i <= current
                    ? null
                    : Colors.white.withValues(alpha: 0.12),
                boxShadow: i == current
                    ? [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.6),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
