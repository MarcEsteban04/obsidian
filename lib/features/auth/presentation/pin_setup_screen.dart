import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/auth_controller.dart';
import 'widgets/pin_entry.dart';
import 'widgets/pin_screen_layout.dart';
import 'widgets/step_indicator.dart';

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
  int _errorTick = 0;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  int get _totalSteps =>
      ref.watch(authControllerProvider).biometricsAvailable ? 3 : 2;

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
      setState(() {
        _mismatch = true;
        _errorTick++;
      });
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
    final progress = StepIndicator(current: _step.index, total: _totalSteps);

    return PopScope(
      canPop: _step == _Step.create,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: _step == _Step.biometrics
            ? _BiometricsStep(
                key: const ValueKey('biometrics'),
                progress: progress,
                busy: _saving,
                onEnable: _enableBiometrics,
                onSkip: () => _finish(enableBiometrics: false),
              )
            : PinScreenLayout(
                key: const ValueKey('pin'),
                onBack: _saving ? null : _back,
                progress: progress,
                errorTick: _errorTick,
                title: _step == _Step.create
                    ? 'Create your PIN'
                    : 'Confirm your PIN',
                message: switch ((_step, _mismatch, _saving)) {
                  (_, _, true) => 'Securing your vault…',
                  (_Step.confirm, true, _) => "Those didn't match. Try again.",
                  (_Step.confirm, _, _) => 'Type the same 6 digits again.',
                  _ => 'Pick 6 digits only you will know.',
                },
                isError: _mismatch,
                child: PinEntry(
                  key: ValueKey(_step),
                  onSubmit: _step == _Step.create ? _onCreate : _onConfirm,
                ),
              ),
      ),
    );
  }
}

class _BiometricsStep extends StatelessWidget {
  const _BiometricsStep({
    super.key,
    required this.progress,
    required this.busy,
    required this.onEnable,
    required this.onSkip,
  });

  final Widget progress;
  final bool busy;
  final VoidCallback onEnable;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              children: [
                SizedBox(height: 36, child: Center(child: progress)),
                const Spacer(),
                const _FaceScanOrb(),
                const SizedBox(height: AppSpacing.xxl + 8),
                Text(
                  'Unlock with a glance',
                  style: text.headlineMedium?.copyWith(fontSize: 28),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  "Use your phone's face recognition to open the vault. "
                  'Your PIN always works as a backup.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                  label: 'Turn on Face unlock',
                  icon: Icons.face_unlock_rounded,
                  onPressed: busy ? null : onEnable,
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

/// Face glyph with a scan line sweeping over it and sonar-like rings
/// pulsing outward.
class _FaceScanOrb extends StatefulWidget {
  const _FaceScanOrb();

  @override
  State<_FaceScanOrb> createState() => _FaceScanOrbState();
}

class _FaceScanOrbState extends State<_FaceScanOrb>
    with SingleTickerProviderStateMixin {
  late final _rings = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  static const _size = 120.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rings.stop();
    } else if (!_rings.isAnimating) {
      _rings.repeat();
    }
  }

  @override
  void dispose() {
    _rings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size * 2,
      child: AnimatedBuilder(
        animation: _rings,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Builder(
                builder: (context) {
                  final t = (_rings.value + i / 3) % 1;
                  return Container(
                    width: _size * (1 + t),
                    height: _size * (1 + t),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.ink.withValues(
                          alpha: 0.35 * math.pow(1 - t, 2).toDouble(),
                        ),
                        width: 1.5,
                      ),
                    ),
                  );
                },
              ),
            child!,
            // A scan line gliding down and back up across the face.
            ClipOval(
              child: SizedBox.square(
                dimension: _size,
                child: Align(
                  alignment: Alignment(
                    0,
                    0.62 * math.sin(_rings.value * 2 * math.pi),
                  ),
                  child: Container(
                    width: _size * 0.72,
                    height: 2.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        colors: [
                          AppColors.onInk.withValues(alpha: 0),
                          AppColors.onInk.withValues(alpha: 0.85),
                          AppColors.onInk.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        child: Container(
          width: _size,
          height: _size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.ink,
          ),
          child: const Icon(
            Icons.face_unlock_rounded,
            size: 58,
            color: AppColors.onInk,
          ),
        ),
      ),
    );
  }
}
