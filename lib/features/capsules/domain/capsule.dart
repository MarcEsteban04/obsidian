enum CapsuleState { sealed, ready, opened }

/// A message (and photos) sealed until [unlockAt]: until then even the
/// owner only sees the title and a countdown.
class Capsule {
  const Capsule({
    this.id,
    required this.title,
    this.message = '',
    required this.unlockAt,
    required this.createdAt,
    this.openedAt,
    this.photoCount = 0,
  });

  /// Null until stored.
  final int? id;
  final String title;
  final String message;
  final DateTime unlockAt;
  final DateTime createdAt;
  final DateTime? openedAt;

  /// Photos sealed inside (they join Photos once it's opened).
  final int photoCount;

  CapsuleState stateAt(DateTime now) {
    if (openedAt != null) return CapsuleState.opened;
    return now.isBefore(unlockAt) ? CapsuleState.sealed : CapsuleState.ready;
  }

  /// Share of the wait already behind us, 0..1.
  double progressAt(DateTime now) {
    final total = unlockAt.difference(createdAt).inSeconds;
    if (total <= 0) return 1;
    final done = now.difference(createdAt).inSeconds;
    return (done / total).clamp(0, 1).toDouble();
  }

  Capsule copyWith({int? id, DateTime? openedAt, int? photoCount}) {
    return Capsule(
      id: id ?? this.id,
      title: title,
      message: message,
      unlockAt: unlockAt,
      createdAt: createdAt,
      openedAt: openedAt ?? this.openedAt,
      photoCount: photoCount ?? this.photoCount,
    );
  }
}
