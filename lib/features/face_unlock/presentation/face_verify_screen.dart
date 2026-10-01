import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/face_scanner.dart';
import '../data/face_template_store.dart';
import '../domain/face_template.dart';
import 'face_prompts.dart';
import 'widgets/face_scan_frame.dart';
import 'widgets/face_scan_scaffold.dart';

enum _Step { starting, scanning, matched, failed, unavailable }

/// Unlocks with your face: it has to match the enrolled template on two
/// frames in a row and blink once (so a printed photo won't do). Pops
/// `true` on success; the PIN is always one tap away.
class FaceVerifyScreen extends ConsumerStatefulWidget {
  const FaceVerifyScreen({super.key});

  static Future<bool> show(BuildContext context) async {
    final ok = await Navigator.of(context, rootNavigator: true).push<bool>(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const FaceVerifyScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    return ok ?? false;
  }

  @override
  ConsumerState<FaceVerifyScreen> createState() => _FaceVerifyScreenState();
}

class _FaceVerifyScreenState extends ConsumerState<FaceVerifyScreen> {
  final _scanner = FaceScanner();
  FaceTemplate? _template;
  _Step _step = _Step.starting;
  FaceIssue? _issue;
  String? _error;
  int _streak = 0;
  bool _recognised = false;
  bool _sawOpenEyes = false;
  bool _blinked = false;
  Timer? _timeout;

  static const _neededStreak = 2;
  static const _giveUpAfter = Duration(seconds: 15);

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final template = await ref.read(faceTemplateStoreProvider).load();
    if (template == null) {
      setState(() {
        _step = _Step.unavailable;
        _error = 'Set up Face unlock again in Settings.';
      });
      return;
    }
    _template = template;
    try {
      await _scanner.start(_onReading);
      if (mounted) _scan();
    } on FaceCameraUnavailable catch (e) {
      if (mounted) {
        setState(() {
          _step = _Step.unavailable;
          _error = e.message;
        });
      }
    }
  }

  void _scan() {
    setState(() {
      _step = _Step.scanning;
      _streak = 0;
      _recognised = false;
      _sawOpenEyes = false;
      _blinked = false;
    });
    _timeout?.cancel();
    _timeout = Timer(_giveUpAfter, () {
      if (mounted && _step == _Step.scanning) {
        HapticFeedback.heavyImpact();
        setState(() => _step = _Step.failed);
      }
    });
  }

  void _onReading(FaceReading reading) {
    if (!mounted || _step != _Step.scanning) return;

    final eyes = reading.eyesOpen;
    if (eyes != null) {
      if (eyes > 0.7) _sawOpenEyes = true;
      if (_sawOpenEyes && eyes < 0.25) _blinked = true;
    }

    final embedding = reading.embedding;
    if (reading.usable && embedding != null) {
      final match = _template!.matches(embedding);
      _streak = match ? _streak + 1 : 0;
      if (_streak >= _neededStreak) _recognised = true;
    }

    if (_recognised && _blinked) {
      _succeed();
    } else {
      setState(() => _issue = reading.issue);
    }
  }

  Future<void> _succeed() async {
    _timeout?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _step = _Step.matched);
    await _scanner.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (_step) {
      _Step.starting => ('Face unlock', 'Opening the front camera…'),
      _Step.scanning when _recognised => (
        'Blink once',
        'Just to be sure it’s really you.',
      ),
      _Step.scanning => (
        'Look at your phone',
        FacePrompts.issue(_issue) ?? 'Hold still for a moment.',
      ),
      _Step.matched => ('Welcome back', 'Opening your vault…'),
      _Step.failed => (
        'Didn’t recognise you',
        'Try again in better light, or use your PIN.',
      ),
      _Step.unavailable => ('Face unlock unavailable', _error ?? ''),
    };

    return FaceScanScaffold(
      camera: _scanner.camera,
      title: title,
      message: message,
      tone: switch (_step) {
        _Step.matched => FaceScanTone.success,
        _Step.failed || _Step.unavailable => FaceScanTone.failure,
        _ => FaceScanTone.scanning,
      },
      onClose: () => Navigator.pop(context, false),
      footer: switch (_step) {
        _Step.failed => Row(
          spacing: 12,
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: _scan,
              ),
            ),
            Expanded(child: _UsePin(onTap: () => Navigator.pop(context))),
          ],
        ),
        _Step.matched => null,
        _ => _UsePin(onTap: () => Navigator.pop(context, false)),
      },
    );
  }
}

class _UsePin extends StatelessWidget {
  const _UsePin({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.dialpad_rounded, size: 18),
        label: const Text('Use PIN instead'),
        style: TextButton.styleFrom(foregroundColor: AppColors.ink),
      ),
    );
  }
}
