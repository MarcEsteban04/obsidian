import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../core/widgets/glow_button.dart';
import '../../application/links_controller.dart';
import '../../domain/link_item.dart';
import '../link_actions.dart';
import 'favorite_button.dart';
import 'link_avatar.dart';

/// Glass sheet with everything about one link and what you can do with it.
class LinkDetailsSheet extends ConsumerWidget {
  const LinkDetailsSheet({super.key, required this.linkId});

  final int linkId;

  static Future<void> show(BuildContext context, LinkItem link) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      elevation: 0,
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

    return SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.md),
      child: GlassPanel(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                LinkAvatar(host: link.host, size: 56),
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
                          color: AppColors.links,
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
              onCopy: () => LinkActions.copy(context, link),
            ),
            if (link.note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg + 4),
              Text(
                'NOTE',
                style: text.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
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
                  child: GlowButton(
                    label: 'Open link',
                    icon: Icons.open_in_new_rounded,
                    glow: false,
                    onPressed: () => LinkActions.open(context, link),
                  ),
                ),
                const SizedBox(width: 10),
                _SquareAction(
                  icon: Icons.edit_outlined,
                  label: 'Edit',
                  onTap: () {
                    final router = GoRouter.of(context);
                    Navigator.pop(context);
                    router.push(AppRoutes.linkEdit(link.id!));
                  },
                ),
                const SizedBox(width: 10),
                _SquareAction(
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete',
                  color: AppColors.danger,
                  onTap: () {
                    // Act while this sheet's context is still mounted.
                    LinkActions.delete(context, ref, link);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UrlBox extends StatelessWidget {
  const _UrlBox({required this.url, required this.onCopy});

  final String url;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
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
          IconButton(
            tooltip: 'Copy link',
            onPressed: () {
              HapticFeedback.selectionClick();
              onCopy();
            },
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: AppColors.accentBright,
            ),
          ),
        ],
      ),
    );
  }
}

/// 60×60 secondary action matching the primary button's height.
class _SquareAction extends StatelessWidget {
  const _SquareAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.textPrimary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: color.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: color.withValues(alpha: 0.18)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox.square(
            dimension: 60,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}
