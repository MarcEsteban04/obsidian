import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/security/pin_hasher.dart';
import '../../../core/security/secure_store.dart';

/// Loaded once at startup in `main.dart` and injected via an override.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('AuthRepository must be overridden'),
);

/// Persists the PIN hash, biometric preference and brute-force counters in
/// the platform keystore. Reads are cached so the UI can query synchronously.
class AuthRepository {
  AuthRepository(this._store);

  final FlutterSecureStorage _store;

  String? _pinHash;
  bool _biometricsEnabled = false;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  bool get hasPin => _pinHash != null;
  bool get biometricsEnabled => _biometricsEnabled;
  int get failedAttempts => _failedAttempts;
  DateTime? get lockoutUntil => _lockoutUntil;

  Future<void> load() async {
    final values = await _store.readAll();
    _pinHash = values[SecureKeys.pinHash];
    _biometricsEnabled = values[SecureKeys.biometricsEnabled] == 'true';
    _failedAttempts =
        int.tryParse(values[SecureKeys.failedAttempts] ?? '') ?? 0;
    final until = int.tryParse(values[SecureKeys.lockoutUntil] ?? '');
    _lockoutUntil = until == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(until);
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

  Future<void> setBiometricsEnabled(bool enabled) async {
    await _store.write(
      key: SecureKeys.biometricsEnabled,
      value: enabled.toString(),
    );
    _biometricsEnabled = enabled;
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
