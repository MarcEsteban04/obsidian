import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/biometric_service.dart';
import '../data/auth_repository.dart';
import 'auth_state.dart';
import 'lockout_policy.dart';

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

enum PinResult { success, wrongPin, lockedOut }

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);
  BiometricService get _biometrics => ref.read(biometricServiceProvider);

  @override
  AuthState build() {
    _refreshBiometricAvailability();
    return AuthState(
      status: _repo.hasPin ? AuthStatus.locked : AuthStatus.needsSetup,
      biometricsEnabled: _repo.biometricsEnabled,
      failedAttempts: _repo.failedAttempts,
      lockoutUntil: _repo.lockoutUntil,
    );
  }

  Future<void> _refreshBiometricAvailability() async {
    final available = await _biometrics.isAvailable();
    state = state.copyWith(biometricsAvailable: available);
  }

  /// Prompts for biometrics without unlocking — used to confirm opt-in.
  Future<bool> confirmBiometrics() => _biometrics.authenticate();

  /// First run: store the new PIN and open the vault.
  Future<void> completeSetup({
    required String pin,
    required bool enableBiometrics,
  }) async {
    await _repo.setPin(pin);
    await _repo.setBiometricsEnabled(enableBiometrics);
    state = state.copyWith(
      status: AuthStatus.unlocked,
      biometricsEnabled: enableBiometrics,
    );
  }

  Future<PinResult> unlockWithPin(String pin) async {
    if (state.isLockedOut) return PinResult.lockedOut;

    if (await _repo.verifyPin(pin)) {
      await _unlock();
      return PinResult.success;
    }

    final delay = LockoutPolicy.delayFor(_repo.failedAttempts + 1);
    final until = delay == null ? null : DateTime.now().add(delay);
    await _repo.recordFailure(lockoutUntil: until);
    state = state.copyWith(
      failedAttempts: _repo.failedAttempts,
      lockoutUntil: () => until,
    );
    return until == null ? PinResult.wrongPin : PinResult.lockedOut;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!state.canUseBiometrics) return false;
    final ok = await _biometrics.authenticate();
    if (ok) await _unlock();
    return ok;
  }

  Future<void> _unlock() async {
    await _repo.resetFailures();
    state = state.copyWith(
      status: AuthStatus.unlocked,
      failedAttempts: 0,
      lockoutUntil: () => null,
    );
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    await _repo.setBiometricsEnabled(enabled);
    state = state.copyWith(biometricsEnabled: enabled);
  }

  void lock() {
    if (state.status == AuthStatus.unlocked) {
      state = state.copyWith(status: AuthStatus.locked);
    }
  }
}
