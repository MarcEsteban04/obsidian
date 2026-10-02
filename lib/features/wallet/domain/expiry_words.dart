import 'wallet_card.dart';

/// Plain words for when a card expires: "Expires in 12 days", "Expired
/// yesterday", "Expires in 3 years".
abstract final class ExpiryWords {
  /// Null when the card has no expiry date.
  static String? of(WalletCard card, DateTime now) {
    final days = card.daysToExpiry(now);
    if (days == null) return null;
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    if (days == -1) return 'Expired yesterday';
    if (days > 0) return 'Expires in ${_span(days)}';
    return 'Expired ${_span(-days)} ago';
  }

  static String _span(int days) {
    if (days < 60) return _n(days, 'day');
    if (days < 730) return _n((days / 30.4).round(), 'month');
    return _n(days ~/ 365, 'year');
  }

  static String _n(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';
}
