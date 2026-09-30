import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ambient_background.dart';
import '../application/auth_controller.dart';
import 'widgets/pin_entry.dart';
import 'widgets/pin_screen_layout.dart';

enum _Step { create, confirm, biometrics }

/// First-run PIN creation: create → confirm → optional biometrics.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  _Step _step = _Step.create;
  String? _pin;
  bool _mismatch = false;
  bool _saving = false;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<bool> _onCreate(String pin) async {
    setState(() {
      _pin = pin;
      _mismatch = false;
      _step = _Step.confirm;
    });
    return true;
  }

  Future<bool> _onConfirm(String pin) async {
    if (pin != _pin) {
      setState(() => _mismatch = true);
      return false;
    }
    if (ref.read(authControllerProvider).biometricsAvailable) {
      setState(() => _step = _Step.biometrics);
      return true;
    }
    await _finish(enableBiometrics: false);
    return true;
  }

  Future<void> _finish({required bool enableBiometrics}) async {
    setState(() => _saving = true);
    // Unlocking flips auth state; the router then takes over navigation.
    await _auth.completeSetup(pin: _pin!, enableBiometrics: enableBiometrics);
  }

  Future<void> _enableBiometrics() async {
    final confirmed = await _auth.confirmBiometrics();
    if (!mounted || !confirmed) return;
    await _finish(enableBiometrics: true);
  }

  void _back() {
    switch (_step) {
      case _Step.create:
        context.pop();
      case _Step.confirm:
        setState(() {
          _step = _Step.create;
          _mismatch = false;
        });
      case _Step.biometrics:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == _Step.create,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: _step == _Step.biometrics
          ? _BiometricsStep(
              busy: _saving,
              onEnable: _enableBiometrics,
              onSkip: () => _finish(enableBiometrics: false),
            )
          : PinScreenLayout(
              onBack: _saving ? null : _back,
              title: _step == _Step.create
                  ? 'Create your PIN'
                  : 'Confirm your PIN',
              message: switch ((_step, _mismatch, _saving)) {
                (_, _, true) => 'Securing your vault…',
                (_Step.confirm, true, _) => "PINs don't match. Try again.",
                (_Step.confirm, _, _) => 'Enter the same 6 digits again.',
                _ => 'Choose 6 digits to unlock your vault.',
              },
              isError: _mismatch,
              child: PinEntry(
                key: ValueKey(_step),
                onSubmit: _step == _Step.create ? _onCreate : _onConfirm,
              ),
            ),
    );
  }
}

class _BiometricsStep extends StatelessWidget {
  const _BiometricsStep({
    required this.busy,
    required this.onEnable,
    required this.onSkip,
  });

  final bool busy;
  final VoidCallback onEnable;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.12),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.3),
                        blurRadius: 48,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.fingerprint_rounded,
                    size: 56,
                    color: AppColors.accentBright,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'Unlock with biometrics?',
                  style: text.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Open your vault with a touch or a glance. '
                  'Your PIN always works as a backup.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: busy ? null : onEnable,
                  child: const Text('Enable biometrics'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: busy ? null : onSkip,
                  child: const Text('Maybe later'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
