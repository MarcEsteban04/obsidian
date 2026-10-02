import '../../../core/database/trash.dart';

enum TrashKind { link, login, note, photo, card, file }

/// One thing in Recently deleted. [item] is the original (a LinkItem,
/// PasswordEntry, NoteItem, MemoryItem, WalletCard or VaultFile), kept for restoring.
class TrashEntry {
  const TrashEntry({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.deletedAt,
    required this.item,
  });

  final TrashKind kind;
  final int id;
  final String title;
  final String subtitle;
  final DateTime deletedAt;
  final Object item;

  DateTime get erasesAt => Trash.erasesAt(deletedAt);

  /// Whole days left before it's erased, at least 0.
  int daysLeftAt(DateTime now) {
    final left = erasesAt.difference(now);
    if (left.isNegative) return 0;
    return (left.inHours / 24).ceil();
  }

  /// Share of the 30 days still left, 0..1.
  double remainingAt(DateTime now) {
    final left = erasesAt.difference(now).inSeconds / Trash.keepFor.inSeconds;
    return left.clamp(0, 1).toDouble();
  }
}
