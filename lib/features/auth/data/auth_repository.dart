import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/security/pin_hasher.dart';
import '../../../core/security/secure_store.dart';

/// Loaded once at startup in `main.dart` and injected via an override.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('AuthRepository must be overridden'),
);

/// Persists the PIN hash, Face unlock preference and brute-force counters in
/// the platform keystore. Reads are cached so the UI can query synchronously.
class AuthRepository {
  AuthRepository(this._store);

  final FlutterSecureStorage _store;

  static const defaultAutoLock = Duration(seconds: 30);

  String? _pinHash;
  bool _faceUnlockEnabled = false;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Duration _autoLockAfter = defaultAutoLock;
  bool _hideInRecents = false;

  bool get hasPin => _pinHash != null;
  bool get faceUnlockEnabled => _faceUnlockEnabled;
  int get failedAttempts => _failedAttempts;
  DateTime? get lockoutUntil => _lockoutUntil;
  Duration get autoLockAfter => _autoLockAfter;
  bool get hideInRecents => _hideInRecents;

  Future<void> load() async {
    final values = await _store.readAll();
    _pinHash = values[SecureKeys.pinHash];
    _faceUnlockEnabled = values[SecureKeys.faceUnlockEnabled] == 'true';
    _failedAttempts =
        int.tryParse(values[SecureKeys.failedAttempts] ?? '') ?? 0;
    final until = int.tryParse(values[SecureKeys.lockoutUntil] ?? '');
    _lockoutUntil = until == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(until);
    final autoLock = int.tryParse(values[SecureKeys.autoLockSeconds] ?? '');
    _autoLockAfter = autoLock == null
        ? defaultAutoLock
        : Duration(seconds: autoLock);
    _hideInRecents = values[SecureKeys.hideInRecents] == 'true';
  }

  Future<void> setAutoLockAfter(Duration duration) async {
    await _store.write(
      key: SecureKeys.autoLockSeconds,
      value: duration.inSeconds.toString(),
    );
    _autoLockAfter = duration;
  }

  Future<void> setHideInRecents(bool hide) async {
    await _store.write(key: SecureKeys.hideInRecents, value: hide.toString());
    _hideInRecents = hide;
  }

  Future<void> setPin(String pin) async {
    final hash = await PinHasher.hash(pin);
    await _store.write(key: SecureKeys.pinHash, value: hash);
    _pinHash = hash;
  }

  Future<bool> verifyPin(String pin) async {
    final hash = _pinHash;
    if (hash == null) return false;
    return PinHasher.verify(pin, hash);
  }

  Future<void> setFaceUnlockEnabled(bool enabled) async {
    await _store.write(
      key: SecureKeys.faceUnlockEnabled,
      value: enabled.toString(),
    );
    _faceUnlockEnabled = enabled;
  }

  Future<void> recordFailure({required DateTime? lockoutUntil}) async {
    _failedAttempts++;
    _lockoutUntil = lockoutUntil;
    await _store.write(
      key: SecureKeys.failedAttempts,
      value: _failedAttempts.toString(),
    );
    if (lockoutUntil != null) {
      await _store.write(
        key: SecureKeys.lockoutUntil,
        value: lockoutUntil.millisecondsSinceEpoch.toString(),
      );
    }
  }

  Future<void> resetFailures() async {
    _failedAttempts = 0;
    _lockoutUntil = null;
    await _store.delete(key: SecureKeys.failedAttempts);
    await _store.delete(key: SecureKeys.lockoutUntil);
  }
}
