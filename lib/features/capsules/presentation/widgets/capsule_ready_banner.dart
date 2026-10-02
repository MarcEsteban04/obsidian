import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../application/capsules_controller.dart';
import '../../domain/capsule.dart';
import '../../domain/capsule_time.dart';
import 'capsule_orb.dart';

/// On Home, the day a capsule unlocks: "A time capsule is ready".
/// Shows nothing when none is waiting to be opened.
class CapsuleReadyBanner extends ConsumerWidget {
  const CapsuleReadyBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final ready = [
      for (final c in ref.watch(capsulesControllerProvider).value ?? const [])
        if (c.stateAt(now) == CapsuleState.ready) c,
    ];
    if (ready.isEmpty) return const SizedBox.shrink();

    final first = ready.first;
    final text = Theme.of(context).textTheme;
    final waited = CapsuleTime.span(now.difference(first.createdAt));

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        button: true,
        label: 'Time capsule ready: ${first.title}',
        excludeSemantics: true,
        child: Pressable(
          onTap: () => context.push(
            ready.length == 1
                ? AppRoutes.capsuleView(first.id!)
                : AppRoutes.capsules,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: AppColors.background,
              border: Border.all(color: AppColors.ink, width: 1.5),
            ),
            child: Row(
              children: [
                const CapsuleOrb(
                  state: CapsuleState.ready,
                  progress: 1,
                  size: 52,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ready.length == 1
                            ? 'A time capsule is ready'
                            : '${ready.length} time capsules are ready',
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ready.length == 1
                            ? '“${first.title}”, sealed $waited ago'
                            : 'Tap to see which ones',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.ink,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
