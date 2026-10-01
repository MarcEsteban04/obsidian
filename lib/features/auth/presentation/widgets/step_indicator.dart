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
                color: i <= current
                    ? AppColors.ink
                    : AppColors.surfaceHighlight,
              ),
            ),
        ],
      ),
    );
  }
}
