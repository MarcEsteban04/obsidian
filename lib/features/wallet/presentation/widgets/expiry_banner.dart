import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/pressable.dart';
import '../../application/wallet_controller.dart';
import '../../domain/expiry_words.dart';
import '../../domain/wallet_card.dart';

/// Home's heads-up when a card has expired or is about to. Shows nothing
/// while every card is fine.
class ExpiryBanner extends ConsumerWidget {
  const ExpiryBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final due = [
      for (final c in ref.watch(walletControllerProvider).value ?? const [])
        if (c.expiryAt(now) case CardExpiry.soon || CardExpiry.expired) c,
    ]..sort((a, b) => a.expiresOn!.compareTo(b.expiresOn!));
    if (due.isEmpty) return const SizedBox.shrink();

    final text = Theme.of(context).textTheme;
    final first = due.first;
    final expired = first.expiryAt(now) == CardExpiry.expired;
    final others = due.length - 1;
    final words = ExpiryWords.of(first, now)!;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Pressable(
        onTap: () => context.push(
          others == 0 ? AppRoutes.cardView(first.id!) : AppRoutes.wallet,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: AppColors.background,
            border: Border.all(
              color: expired ? AppColors.danger : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: expired ? AppColors.danger : AppColors.ink,
                ),
                child: const Icon(
                  Icons.event_busy_rounded,
                  size: 21,
                  color: AppColors.onInk,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${first.title}: ${words.toLowerCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      others == 0
                          ? expired
                                ? 'Time to renew it'
                                : 'Renew it before it lapses'
                          : '$others more '
                                '${others == 1 ? 'card needs' : 'cards need'} '
                                'renewing',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
