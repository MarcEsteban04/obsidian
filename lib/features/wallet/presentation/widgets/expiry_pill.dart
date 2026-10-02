import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/wallet_card.dart';

/// Small tag with a card's expiry: red once expired, solid while it runs
/// out, quiet otherwise. Nothing for cards that never expire.
class ExpiryPill extends StatelessWidget {
  const ExpiryPill({
    super.key,
    required this.card,
    required this.now,
    this.onDark = false,
  });

  final WalletCard card;
  final DateTime now;

  /// Drawn over a card face rather than on paper.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final expiry = card.expiryAt(now);
    final date = card.expiresOn;
    if (expiry == CardExpiry.none || date == null) {
      return const SizedBox.shrink();
    }

    final days = card.daysToExpiry(now)!;
    final (label, background, foreground) = switch (expiry) {
      CardExpiry.expired => ('Expired', AppColors.danger, AppColors.onInk),
      CardExpiry.soon => (
        days == 0
            ? 'Expires today'
            : '$days ${days == 1 ? 'day' : 'days'} left',
        onDark ? AppColors.onInk : AppColors.ink,
        onDark ? AppColors.ink : AppColors.onInk,
      ),
      _ => (
        'Exp ${date.month.toString().padLeft(2, '0')}/'
            '${(date.year % 100).toString().padLeft(2, '0')}',
        onDark ? Colors.white.withValues(alpha: 0.16) : AppColors.surface,
        onDark ? AppColors.onInk : AppColors.textSecondary,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: background,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
