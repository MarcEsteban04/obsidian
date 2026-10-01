import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';

/// One proposed item in the import review: tap to include or leave out.
class ImportItemTile extends StatelessWidget {
  const ImportItemTile({
    super.key,
    required this.icon,
    required this.title,
    required this.lines,
    required this.selected,
    required this.onToggle,
    this.duplicate = false,
    this.sensitive = false,
  });

  final IconData icon;
  final String title;

  /// Detail lines under the title (username, URL, first lines of a note).
  final List<String> lines;
  final bool selected;
  final VoidCallback onToggle;

  /// Already in the vault.
  final bool duplicate;

  /// Show the details masked.
  final bool sensitive;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '$title${duplicate ? ', already saved' : ''}',
      excludeSemantics: true,
      child: Pressable(
        onTap: onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: AppColors.background,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: sensitive ? AppColors.ink : AppColors.surface,
                ),
                child: Icon(
                  sensitive ? Icons.lock_rounded : icon,
                  size: 20,
                  color: sensitive ? AppColors.onInk : AppColors.ink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (duplicate) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              color: AppColors.surface,
                            ),
                            child: Text(
                              'Already saved',
                              style: text.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    for (final line in lines)
                      if (line.isNotEmpty)
                        Text(
                          sensitive ? '•' * 10 : line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.ink : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.ink : AppColors.textMuted,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.onInk,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
