import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import 'lock_suspension.dart';

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => BiometricService(LocalAuthentication()),
);

/// Thin wrapper around `local_auth` that never throws.
class BiometricService {
  BiometricService(this._auth);

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> authenticate() async {
    try {
      // The system prompt can background the app; don't let that relock it.
      return await LockSuspension.during(
        () => _auth.authenticate(
          localizedReason: 'Unlock your Obsidian vault',
          biometricOnly: true,
        ),
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
