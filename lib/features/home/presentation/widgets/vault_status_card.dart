import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/guardian_avatar.dart';
import 'protection_ring.dart';

/// Hero card: an ink panel with the vault's status and protection score,
/// and the purple Guardian breaking out over its top edge.
class VaultStatusCard extends StatelessWidget {
  const VaultStatusCard({
    super.key,
    required this.activeProtections,
    required this.totalProtections,
  });

  final int activeProtections;
  final int totalProtections;

  static const _mascotOverhang = 40.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: _mascotOverhang),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: AppColors.inkGradient,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SecuredPill(),
                    const SizedBox(height: 14),
                    Text(
                      'Locked tight,\njust for you.',
                      style: text.headlineSmall?.copyWith(
                        fontSize: 25,
                        height: 1.12,
                        color: AppColors.onInk,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        ProtectionRing(
                          value: activeProtections / totalProtections,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$activeProtections of $totalProtections',
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.onInk,
                              ),
                            ),
                            Text(
                              'protections on',
                              style: text.bodySmall?.copyWith(
                                color: AppColors.onInkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 112),
            ],
          ),
        ),
        const Positioned(
          right: -12,
          top: 0,
          child: GuardianAvatar(size: 172, backdrop: false),
        ),
      ],
    );
  }
}

class _SecuredPill extends StatelessWidget {
  const _SecuredPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Vault secured',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.onInk, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
