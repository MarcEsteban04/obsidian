import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// "Encrypting 2 of 5…" with a progress bar, shown while photos import.
class ImportProgressBanner extends StatelessWidget {
  const ImportProgressBanner({
    super.key,
    required this.done,
    required this.total,
  });

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = (done + 1).clamp(1, total);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.memories.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.memories.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.memories,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  total == 1
                      ? 'Encrypting your photo…'
                      : 'Encrypting $current of $total…',
                  style: text.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0 : done / total),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 5,
                color: AppColors.memories,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
