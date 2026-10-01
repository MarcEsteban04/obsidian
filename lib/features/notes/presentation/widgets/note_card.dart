import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/note_item.dart';

/// One note in the list. Sensitive notes show a masked preview.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final NoteItem note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview = note.lines.take(2).join('  ·  ');

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: note.isSensitive ? AppColors.ink : AppColors.surface,
              ),
              child: Icon(
                note.isSensitive
                    ? Icons.lock_rounded
                    : Icons.sticky_note_2_outlined,
                size: 21,
                color: note.isSensitive ? AppColors.onInk : AppColors.ink,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    note.isSensitive
                        ? 'Sensitive · ${RelativeDate.format(note.updatedAt)}'
                        : RelativeDate.format(note.updatedAt),
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    if (note.isSensitive)
                      const _MaskedPreview()
                    else
                      Text(
                        preview,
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
              isFavorite: note.isFavorite,
              onPressed: onToggleFavorite,
            ),
          ],
        ),
      ),
    );
  }
}

/// Grey bars standing in for hidden text.
class _MaskedPreview extends StatelessWidget {
  const _MaskedPreview();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
      width: width,
      height: 8,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: AppColors.surfaceHighlight,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(spacing: 6, children: [bar(64), bar(38), bar(82)]),
    );
  }
}
