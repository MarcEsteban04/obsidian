import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/section_page.dart';
import '../application/wallet_controller.dart';
import '../domain/wallet_card.dart';
import 'widgets/wallet_stack.dart';

enum _WalletFilter { all, favorites, expiring }

/// IDs and cards, tucked into each other like a real wallet.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  _WalletFilter _filter = _WalletFilter.all;

  static bool _expiring(WalletCard card, DateTime now) =>
      switch (card.expiryAt(now)) {
        CardExpiry.soon || CardExpiry.expired => true,
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(walletControllerProvider);
    final cards = async.value ?? const <WalletCard>[];
    final now = DateTime.now();
    final expiring = cards.where((c) => _expiring(c, now)).length;
    final anyExpired = cards.any((c) => c.expiryAt(now) == CardExpiry.expired);
    final filter = _filter == _WalletFilter.expiring && expiring == 0
        ? _WalletFilter.all
        : _filter;
    final visible = [
      for (final c in cards)
        if (switch (filter) {
          _WalletFilter.all => true,
          _WalletFilter.favorites => c.isFavorite,
          _WalletFilter.expiring => _expiring(c, now),
        })
          c,
    ];

    // Opaque, so Home doesn't show through while this slides in.
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                      CircleIconButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Add a card',
                        onPressed: () => context.push(AppRoutes.cardNew),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Wallet',
                    subtitle: cards.isEmpty
                        ? 'IDs, licences and cards, always on you.'
                        : '${cards.length} '
                              '${cards.length == 1 ? 'card' : 'cards'}, '
                              'encrypted on this phone.',
                  ),
                ),
              ),
              if (cards.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          FilterPill(
                            label: 'All',
                            count: cards.length,
                            active: filter == _WalletFilter.all,
                            onTap: () =>
                                setState(() => _filter = _WalletFilter.all),
                          ),
                          FilterPill(
                            label: 'Favorites',
                            icon: Icons.star_rounded,
                            count: cards.where((c) => c.isFavorite).length,
                            active: filter == _WalletFilter.favorites,
                            onTap: () => setState(
                              () => _filter = _WalletFilter.favorites,
                            ),
                          ),
                          if (expiring > 0)
                            FilterPill(
                              label: anyExpired ? 'Expired' : 'Expiring soon',
                              icon: Icons.event_busy_rounded,
                              color: anyExpired
                                  ? AppColors.danger
                                  : AppColors.ink,
                              count: expiring,
                              active: filter == _WalletFilter.expiring,
                              onTap: () => setState(
                                () => _filter = _WalletFilter.expiring,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ..._content(async, cards, visible, now),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.navClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    AsyncValue<List<WalletCard>> async,
    List<WalletCard> cards,
    List<WalletCard> visible,
    DateTime now,
  ) {
    if (async.hasError && cards.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              title: "Couldn't open your wallet",
              message: 'Something went wrong reading the vault.',
            ),
          ),
        ),
      ];
    }
    if (async.isLoading && async.value == null) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator(color: AppColors.ink)),
        ),
      ];
    }
    if (cards.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: EmptyState(
              icon: Icons.wallet_rounded,
              color: AppColors.ink,
              title: 'Your wallet is empty',
              message:
                  'Photo the front and back of an ID, passport, licence or '
                  'card. Its numbers are a tap away, and you get a heads-up '
                  'before it expires.',
              hint: 'Tap the + button to add one',
            ),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      return const [
        SliverPadding(
          padding: EdgeInsets.only(top: AppSpacing.xl),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              compact: true,
              icon: Icons.filter_list_off_rounded,
              color: AppColors.ink,
              title: 'No matches',
              message: 'No cards in this filter yet.',
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          0,
        ),
        sliver: SliverToBoxAdapter(
          child: WalletStack(
            // A new key per filter, so the stack fans out afresh.
            key: ValueKey(_filter),
            cards: visible,
            now: now,
            onOpen: (card) => context.push(AppRoutes.cardView(card.id!)),
          ),
        ),
      ),
    ];
  }
}
