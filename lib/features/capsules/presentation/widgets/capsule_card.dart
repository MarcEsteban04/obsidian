import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/capsule.dart';
import '../../domain/capsule_time.dart';
import 'capsule_orb.dart';

/// One capsule in the list: its orb, title and when it opens. Ready ones
/// are inked to stand out.
class CapsuleCard extends StatelessWidget {
  const CapsuleCard({
    super.key,
    required this.capsule,
    required this.now,
    required this.onTap,
  });

  final Capsule capsule;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = capsule.stateAt(now);
    final ready = state == CapsuleState.ready;
    final photos = capsule.photoCount;

    final subtitle = switch (state) {
      CapsuleState.sealed =>
        'Opens ${CapsuleTime.until(capsule.unlockAt.difference(now))} · '
            '${RelativeDate.full(capsule.unlockAt, now: now)}',
      CapsuleState.ready =>
        'Sealed ${CapsuleTime.span(now.difference(capsule.createdAt))} ago',
      CapsuleState.opened => [
        'Opened ${RelativeDate.inline(capsule.openedAt!, now: now)}',
        if (photos > 0) '$photos ${photos == 1 ? 'photo' : 'photos'}',
      ].join(' · '),
    };

    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: AppColors.background,
          border: Border.all(
            color: ready ? AppColors.ink : AppColors.border,
            width: ready ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            CapsuleOrb(state: state, progress: capsule.progressAt(now)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (ready) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: AppColors.ink,
                      ),
                      child: Text(
                        'Ready to open',
                        style: text.labelSmall?.copyWith(
                          color: AppColors.onInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    capsule.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: state == CapsuleState.opened
                          ? AppColors.textSecondary
                          : AppColors.ink,
                    ),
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
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
