import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/vault_snack_bar.dart';
import '../application/auth_controller.dart';
import 'widgets/pin_entry.dart';
import 'widgets/pin_screen_layout.dart';
import 'widgets/step_indicator.dart';

enum _Step { current, create, confirm }

/// Verify the current PIN, then choose and confirm a new one.
class ChangePinScreen extends ConsumerStatefulWidget {
  const ChangePinScreen({super.key});

  @override
  ConsumerState<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends ConsumerState<ChangePinScreen> {
  _Step _step = _Step.current;
  String? _currentPin;
  String? _newPin;
  String? _error;
  bool _saving = false;
  int _errorTick = 0;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  bool _fail(String message) {
    setState(() {
      _error = message;
      _errorTick++;
    });
    return false;
  }

  Future<bool> _onCurrent(String pin) async {
    final result = await _auth.verifyPin(pin);
    if (!mounted) return false;
    switch (result) {
      case PinResult.success:
        setState(() {
          _currentPin = pin;
          _error = null;
          _step = _Step.create;
        });
        return true;
      case PinResult.wrongPin:
        return _fail("That's not your current PIN.");
      case PinResult.lockedOut:
        return _fail('Too many tries. Wait a moment and try again.');
    }
  }

  Future<bool> _onCreate(String pin) async {
    if (pin == _currentPin) return _fail("That's already your PIN.");
    setState(() {
      _newPin = pin;
      _error = null;
      _step = _Step.confirm;
    });
    return true;
  }

  Future<bool> _onConfirm(String pin) async {
    if (pin != _newPin) return _fail("Those didn't match. Try again.");

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    await _auth.changePin(pin);
    router.pop();
    showVaultSnackBar(messenger, 'PIN changed');
    return true;
  }

  void _back() {
    switch (_step) {
      case _Step.current:
        context.pop();
      case _Step.create:
        setState(() {
          _step = _Step.current;
          _error = null;
        });
      case _Step.confirm:
        setState(() {
          _step = _Step.create;
          _error = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, hint, onSubmit) = switch (_step) {
      _Step.current => (
        'Enter current PIN',
        'Confirm it’s you before making changes.',
        _onCurrent,
      ),
      _Step.create => (
        'Choose a new PIN',
        'Pick 6 digits only you will know.',
        _onCreate,
      ),
      _Step.confirm => (
        'Confirm new PIN',
        'Type the same 6 digits again.',
        _onConfirm,
      ),
    };

    return PopScope(
      canPop: _step == _Step.current,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _back();
      },
      child: PinScreenLayout(
        onBack: _saving ? null : _back,
        progress: StepIndicator(current: _step.index, total: 3),
        errorTick: _errorTick,
        title: title,
        message: _saving ? 'Updating your PIN…' : _error ?? hint,
        isError: _error != null,
        child: PinEntry(
          key: ValueKey(_step),
          enabled: !ref.watch(authControllerProvider).isLockedOut,
          onSubmit: onSubmit,
        ),
      ),
    );
  }
}
