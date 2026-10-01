/// Pauses auto-lock while the app deliberately hands control to the system
/// (photo picker, file picker, camera permission), so returning from it doesn't
/// lock the vault mid-task.
abstract final class LockSuspension {
  static int _active = 0;

  static bool get isActive => _active > 0;

  static Future<T> during<T>(Future<T> Function() task) async {
    _active++;
    try {
      return await task();
    } finally {
      _active--;
    }
  }
}
