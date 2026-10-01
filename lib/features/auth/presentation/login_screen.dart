import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_controller.dart';
import '../application/auth_state.dart';
import '../application/lockout_policy.dart';
import '../application/auto_lock_options.dart';
import '../../face_unlock/presentation/face_verify_screen.dart';
import 'widgets/pin_entry.dart';
import 'widgets/pin_keypad.dart';
import 'widgets/pin_screen_layout.dart';

/// Unlocks the vault with the PIN, or Face unlock when enabled.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  Timer? _ticker;
  bool _promptedFace = false;
  bool _scanning = false;
  int _errorTick = 0;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncTicker();
      _maybeScanFace();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Opens the face scan once, as soon as the lock screen appears.
  void _maybeScanFace() {
    if (_promptedFace) return;
    final auth = ref.read(authControllerProvider);
    if (!auth.faceUnlockEnabled || auth.isLockedOut) return;
    _promptedFace = true;
    _scanFace();
  }

  Future<void> _scanFace() async {
    if (_scanning) return;
    _scanning = true;
    final recognised = await FaceVerifyScreen.show(context);
    _scanning = false;
    if (recognised) await _auth.unlockWithFace();
  }

  /// Rebuilds once a second while a lockout countdown is on screen.
  void _syncTicker() {
    final lockedOut = ref.read(authControllerProvider).isLockedOut;
    if (lockedOut && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (!ref.read(authControllerProvider).isLockedOut) {
          _ticker?.cancel();
          _ticker = null;
        }
      });
    }
  }

  Future<bool> _onSubmit(String pin) async {
    final result = await _auth.unlockWithPin(pin);
    _syncTicker();
    if (result != PinResult.success && mounted) {
      setState(() => _errorTick++);
    }
    return result == PinResult.success;
  }

  static String _formatRemaining(Duration d) {
    final seconds = d.inSeconds + 1; // Round up so we never show 0:00.
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  ({String text, bool isError}) _message(AuthState auth) {
    if (auth.isLockedOut) {
      final remaining = auth.lockoutUntil!.difference(DateTime.now());
      return (
        text: 'Too many tries. Wait ${_formatRemaining(remaining)}.',
        isError: true,
      );
    }
    if (auth.failedAttempts > 0) {
      final left = LockoutPolicy.freeAttempts - auth.failedAttempts;
      return (
        text: left > 0
            ? 'Not quite. $left ${left == 1 ? 'try' : 'tries'} left.'
            : 'Not quite. Try again.',
        isError: true,
      );
    }
    return (
      text: auth.faceUnlockEnabled
          ? 'Use Face unlock, or enter your PIN.'
          : 'Enter your PIN to unlock.',
      isError: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final message = _message(auth);

    return PinScreenLayout(
      title: 'Welcome back',
      message: message.text,
      isError: message.isError,
      errorTick: _errorTick,
      footer: _SecuredFooter(autoLockAfter: auth.autoLockAfter),
      child: PinEntry(
        enabled: !auth.isLockedOut,
        onSubmit: _onSubmit,
        leading: auth.faceUnlockEnabled
            ? PinKeypadAction(
                icon: Icons.face_unlock_rounded,
                label: 'Unlock with your face',
                color: AppColors.ink,
                onTap: _scanFace,
              )
            : null,
      ),
    );
  }
}

class _SecuredFooter extends StatelessWidget {
  const _SecuredFooter({required this.autoLockAfter});

  final Duration autoLockAfter;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 14,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Text(
          autoLockAfter == Duration.zero
              ? 'Locks the moment you leave'
              : 'Auto-locks after ${AutoLockOptions.short(autoLockAfter)} away',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
