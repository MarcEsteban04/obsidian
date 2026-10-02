import 'package:flutter/material.dart';

import '../../domain/wallet_card.dart';

/// The icon that stands for each kind of card.
abstract final class CardKindIcon {
  static IconData of(CardKind kind) => switch (kind) {
    CardKind.id => Icons.badge_outlined,
    CardKind.passport => Icons.public_rounded,
    CardKind.license => Icons.directions_car_outlined,
    CardKind.bank => Icons.credit_card_rounded,
    CardKind.health => Icons.health_and_safety_outlined,
    CardKind.membership => Icons.loyalty_outlined,
    CardKind.other => Icons.style_outlined,
  };
}
