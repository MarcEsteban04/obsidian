/// Escalating cooldown after repeated wrong PINs:
/// 5 free attempts, then 30s, 1m, 2m, 4m … capped at 15 minutes.
abstract final class LockoutPolicy {
  static const freeAttempts = 5;
  static const _baseDelay = Duration(seconds: 30);
  static const _maxDelay = Duration(minutes: 15);

  /// Cooldown to apply after the given total number of failures, if any.
  static Duration? delayFor(int failedAttempts) {
    if (failedAttempts < freeAttempts) return null;
    final exponent = (failedAttempts - freeAttempts).clamp(0, 10);
    final delay = _baseDelay * (1 << exponent);
    return delay > _maxDelay ? _maxDelay : delay;
  }
}
