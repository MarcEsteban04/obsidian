import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/wallet_card.dart';
import 'card_face.dart';

/// Cards tucked into each other like a real wallet: each shows its top
/// edge (name, kind, expiry) and the last one shows in full. They fan out
/// from a closed stack when the wallet opens.
class WalletStack extends StatefulWidget {
  const WalletStack({
    super.key,
    required this.cards,
    required this.now,
    required this.onOpen,
  });

  final List<WalletCard> cards;
  final DateTime now;
  final ValueChanged<WalletCard> onOpen;

  /// How much of each tucked-in card shows.
  static const peek = 78.0;

  @override
  State<WalletStack> createState() => _WalletStackState();
}

class _WalletStackState extends State<WalletStack>
    with SingleTickerProviderStateMixin {
  late final _fan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _fan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardHeight = constraints.maxWidth / CardFace.aspectRatio;
        final height = WalletStack.peek * (cards.length - 1) + cardHeight;

        return SizedBox(
          height: height,
          child: AnimatedBuilder(
            animation: _fan,
            builder: (context, _) {
              final t = Curves.easeOutBack.transform(_fan.value);
              return Stack(
                children: [
                  for (final (i, card) in cards.indexed)
                    Positioned(
                      key: ValueKey(card.id),
                      top: WalletStack.peek * i * t,
                      left: 0,
                      right: 0,
                      child: Pressable(
                        scale: 0.985,
                        onTap: () => widget.onOpen(card),
                        // A paper-coloured rim keeps black cards apart
                        // where they overlap, without a shadow.
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: AppColors.background,
                              width: 1.5,
                            ),
                          ),
                          child: CardFace(card: card, now: widget.now),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
