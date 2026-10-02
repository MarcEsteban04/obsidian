/// What sort of card or document a [WalletCard] is.
enum CardKind {
  id('ID card'),
  passport('Passport'),
  license("Driver's licence"),
  bank('Bank card'),
  health('Health card'),
  membership('Membership'),
  other('Other');

  const CardKind(this.label);

  final String label;

  /// Falls back to [other] for anything unknown (e.g. a newer backup).
  static CardKind parse(String? name) =>
      values.where((k) => k.name == name).firstOrNull ?? other;
}

/// How a card's expiry date stands today.
enum CardExpiry { none, valid, soon, expired }

/// An ID, passport, licence or card: its key numbers plus photos of the
/// front and back, encrypted like every other photo in the vault.
class WalletCard {
  const WalletCard({
    this.id,
    required this.kind,
    required this.title,
    this.holder = '',
    this.number = '',
    this.expiresOn,
    this.details = '',
    this.frontFileId,
    this.backFileId,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the card has been stored.
  final int? id;
  final CardKind kind;
  final String title;

  /// Name on the card.
  final String holder;

  /// The card or document number; masked until revealed.
  final String number;

  /// The last day the card is valid, at midnight.
  final DateTime? expiresOn;

  /// Anything else worth keeping, one fact per line.
  final String details;

  /// Encrypted photos of each side, in the shared media store.
  final String? frontFileId;
  final String? backFileId;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Within this long of expiring, a card counts as expiring soon.
  static const soonWindow = Duration(days: 60);

  /// Photos of the card, front first.
  List<String> get photos => [?frontFileId, ?backFileId];

  /// Non-empty lines of [details], each copyable on its own.
  List<String> get detailLines => [
    for (final line in details.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  /// "•••• 4821": enough to tell cards apart without showing the number.
  String get maskedNumber {
    final compact = number.replaceAll(RegExp(r'\s'), '');
    if (compact.isEmpty) return '';
    if (compact.length <= 4) return '•' * compact.length;
    return '•••• ${compact.substring(compact.length - 4)}';
  }

  /// A card stays valid through the whole of its expiry day.
  CardExpiry expiryAt(DateTime now) {
    final end = expiresOn;
    if (end == null) return CardExpiry.none;
    final lastMoment = DateTime(end.year, end.month, end.day + 1);
    if (!now.isBefore(lastMoment)) return CardExpiry.expired;
    if (lastMoment.difference(now) <= soonWindow) return CardExpiry.soon;
    return CardExpiry.valid;
  }

  /// Calendar days from [now] until the expiry date (negative once past).
  int? daysToExpiry(DateTime now) {
    final end = expiresOn;
    if (end == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(end.year, end.month, end.day);
    // Rounded, so a daylight-saving change can't shave off a day.
    return (day.difference(today).inHours / 24).round();
  }

  WalletCard copyWith({
    int? id,
    CardKind? kind,
    String? title,
    String? holder,
    String? number,
    DateTime? Function()? expiresOn,
    String? details,
    String? Function()? frontFileId,
    String? Function()? backFileId,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WalletCard(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      holder: holder ?? this.holder,
      number: number ?? this.number,
      expiresOn: expiresOn == null ? this.expiresOn : expiresOn(),
      details: details ?? this.details,
      frontFileId: frontFileId == null ? this.frontFileId : frontFileId(),
      backFileId: backFileId == null ? this.backFileId : backFileId(),
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
