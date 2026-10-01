enum AuthStatus { needsSetup, locked, unlocked }

class AuthState {
  const AuthState({
    required this.status,
    required this.biometricsEnabled,
    required this.autoLockAfter,
    this.hideInRecents = false,
    this.biometricsAvailable = false,
    this.failedAttempts = 0,
    this.lockoutUntil,
  });

  final AuthStatus status;
  final bool biometricsEnabled;
  final bool biometricsAvailable;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  /// How long the app may sit in the background before it locks.
  final Duration autoLockAfter;

  /// Blank preview in the recents switcher; screenshots blocked.
  final bool hideInRecents;

  bool get canUseBiometrics => biometricsEnabled && biometricsAvailable;

  bool get isLockedOut =>
      lockoutUntil != null && lockoutUntil!.isAfter(DateTime.now());

  AuthState copyWith({
    AuthStatus? status,
    bool? biometricsEnabled,
    bool? biometricsAvailable,
    int? failedAttempts,
    DateTime? Function()? lockoutUntil,
    Duration? autoLockAfter,
    bool? hideInRecents,
  }) {
    return AuthState(
      status: status ?? this.status,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
      biometricsAvailable: biometricsAvailable ?? this.biometricsAvailable,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil: lockoutUntil != null ? lockoutUntil() : this.lockoutUntil,
      autoLockAfter: autoLockAfter ?? this.autoLockAfter,
      hideInRecents: hideInRecents ?? this.hideInRecents,
    );
  }
}
