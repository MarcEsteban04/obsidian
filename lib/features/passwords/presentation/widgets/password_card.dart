import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/letter_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/password_entry.dart';

/// One saved login in the list, with a one-tap password copy.
class PasswordCard extends StatelessWidget {
  const PasswordCard({
    super.key,
    required this.entry,
    required this.isReused,
    required this.onTap,
    required this.onCopy,
  });

  final PasswordEntry entry;
  final bool isReused;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final strength = entry.strength;
    final subtitle = entry.username.isNotEmpty
        ? entry.username
        : entry.host.isNotEmpty
        ? entry.host
        : 'No username';

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.surface.withValues(alpha: 0.9),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Row(
          children: [
            LetterAvatar(text: entry.title),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (entry.isFavorite) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: AppColors.favorite,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    spacing: 6,
                    children: [
                      _Tag(label: strength.label, color: strength.color),
                      if (isReused)
                        const _Tag(label: 'Reused', color: AppColors.danger),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Copy password',
              onPressed: () {
                HapticFeedback.selectionClick();
                onCopy();
              },
              icon: const Icon(
                Icons.copy_rounded,
                size: 20,
                color: AppColors.accentBright,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: color.withValues(alpha: 0.12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
