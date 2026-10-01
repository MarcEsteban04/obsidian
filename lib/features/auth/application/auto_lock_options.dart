/// Choices for how long the vault may sit in the background unlocked.
abstract final class AutoLockOptions {
  static const values = [
    Duration.zero,
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];

  /// "Immediately", "After 30 seconds", "After 1 minute"…
  static String label(Duration d) {
    if (d == Duration.zero) return 'Immediately';
    if (d.inSeconds < 60) return 'After ${d.inSeconds} seconds';
    final minutes = d.inMinutes;
    return 'After $minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }

  /// Compact form for tight spaces: "instantly", "30s", "1 min".
  static String short(Duration d) {
    if (d == Duration.zero) return 'instantly';
    if (d.inSeconds < 60) return '${d.inSeconds}s';
    return '${d.inMinutes} min';
  }
}
