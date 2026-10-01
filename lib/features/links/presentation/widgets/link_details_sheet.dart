import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/copy_icon_button.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/letter_avatar.dart';
import '../../../../core/widgets/square_action_button.dart';
import '../../application/links_controller.dart';
import '../../domain/link_item.dart';
import '../link_actions.dart';

/// Glass sheet with everything about one link and what you can do with it.
class LinkDetailsSheet extends ConsumerWidget {
  const LinkDetailsSheet({super.key, required this.linkId});

  final int linkId;

  static Future<void> show(BuildContext context, LinkItem link) {
    return showAppSheet<void>(
      context,
      builder: (_) => LinkDetailsSheet(linkId: link.id!),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    // Watch the list so favourite toggles reflect here immediately.
    final link = ref
        .watch(linksControllerProvider)
        .value
        ?.where((l) => l.id == linkId)
        .firstOrNull;
    if (link == null) return const SizedBox.shrink();

    final edited = link.updatedAt.difference(link.createdAt).inSeconds > 1;

    return AppSheet(
      children: [
        Row(
          children: [
            LetterAvatar(text: link.host, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    link.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    link.host,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            FavoriteButton(
              size: 28,
              isFavorite: link.isFavorite,
              onPressed: () => ref
                  .read(linksControllerProvider.notifier)
                  .toggleFavorite(link),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        _UrlBox(
          url: link.url,
          onCopy: () => LinkActions.copy(context, link, notify: false),
        ),
        if (link.note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg + 4),
          const EyebrowText('Note'),
          const SizedBox(height: 6),
          Text(link.note, style: text.bodyMedium?.copyWith(height: 1.5)),
        ],
        const SizedBox(height: AppSpacing.lg + 4),
        Text(
          [
            'Saved ${RelativeDate.full(link.createdAt)}',
            if (edited) 'edited ${RelativeDate.format(link.updatedAt)}',
          ].join(' · '),
          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Open link',
                icon: Icons.open_in_new_rounded,
                onPressed: () => LinkActions.open(context, link),
              ),
            ),
            const SizedBox(width: 10),
            SquareActionButton(
              icon: Icons.edit_outlined,
              label: 'Edit',
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push(AppRoutes.linkEdit(link.id!));
              },
            ),
            const SizedBox(width: 10),
            SquareActionButton(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              color: AppColors.danger,
              onTap: () async {
                // The confirmation opens over this sheet; close both once
                // it is gone.
                if (await LinkActions.delete(context, ref, link) &&
                    context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _UrlBox extends StatelessWidget {
  const _UrlBox({required this.url, required this.onCopy});

  final String url;
  final Future<void> Function() onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              url,
              // Without minLines the field would reserve both lines.
              minLines: 1,
              maxLines: 2,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary, height: 1.4),
            ),
          ),
          CopyIconButton(tooltip: 'Copy link', onCopy: onCopy),
        ],
      ),
    );
  }
}
