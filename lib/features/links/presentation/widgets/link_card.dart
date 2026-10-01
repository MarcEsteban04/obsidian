import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/link_item.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/letter_avatar.dart';

/// One saved link in the list.
class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.link,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleFavorite,
  });

  final LinkItem link;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.surface.withValues(alpha: 0.9),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LetterAvatar(text: link.host),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    link.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          link.host,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: AppColors.links,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '  ·  ${RelativeDate.format(link.createdAt)}',
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (link.note.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      link.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            FavoriteButton(
              isFavorite: link.isFavorite,
              onPressed: onToggleFavorite,
            ),
          ],
        ),
      ),
    );
  }
}
