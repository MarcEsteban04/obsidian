enum AuthStatus { needsSetup, locked, unlocked }

class AuthState {
  const AuthState({
    required this.status,
    required this.faceUnlockEnabled,
    required this.autoLockAfter,
    this.hideInRecents = false,
    this.failedAttempts = 0,
    this.lockoutUntil,
  });

  final AuthStatus status;

  /// Unlock by in-app face scan (with a template enrolled).
  final bool faceUnlockEnabled;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  /// How long the app may sit in the background before it locks.
  final Duration autoLockAfter;

  /// Blank preview in the recents switcher; screenshots blocked.
  final bool hideInRecents;

  bool get isLockedOut =>
      lockoutUntil != null && lockoutUntil!.isAfter(DateTime.now());

  AuthState copyWith({
    AuthStatus? status,
    bool? faceUnlockEnabled,
    int? failedAttempts,
    DateTime? Function()? lockoutUntil,
    Duration? autoLockAfter,
    bool? hideInRecents,
  }) {
    return AuthState(
      status: status ?? this.status,
      faceUnlockEnabled: faceUnlockEnabled ?? this.faceUnlockEnabled,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil: lockoutUntil != null ? lockoutUntil() : this.lockoutUntil,
      autoLockAfter: autoLockAfter ?? this.autoLockAfter,
      hideInRecents: hideInRecents ?? this.hideInRecents,
    );
  }
}
