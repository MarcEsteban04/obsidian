import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/file_size.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/vault_file.dart';
import 'file_badge.dart';

/// One file in the list: badge, name, and kind · size · date.
class FileTile extends StatelessWidget {
  const FileTile({
    super.key,
    required this.file,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final VaultFile file;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            FileBadge(name: file.name),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.baseName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      file.format.label,
                      FileSize.format(file.sizeBytes),
                      RelativeDate.format(file.createdAt),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  if (file.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      file.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            FavoriteButton(
              isFavorite: file.isFavorite,
              onPressed: onToggleFavorite,
            ),
          ],
        ),
      ),
    );
  }
}
