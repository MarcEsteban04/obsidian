import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/primary_button.dart';
import '../application/face_scanner.dart';
import '../data/face_template_store.dart';
import '../domain/face_template.dart';
import 'face_prompts.dart';
import 'widgets/face_scan_frame.dart';
import 'widgets/face_scan_scaffold.dart';

enum _Step { starting, straight, turning, blink, done, failed }

/// Teaches Obsidian your face: a few looks straight on, a few with a
/// slight turn, then a blink to prove it's a live face. Pops `true` once
/// the template is saved.
class FaceEnrollScreen extends ConsumerStatefulWidget {
  const FaceEnrollScreen({super.key});

  static Future<bool> show(BuildContext context) async {
    // Above the shell, so the nav bar never covers the camera.
    final saved = await Navigator.of(
      context,
      rootNavigator: true,
    ).push<bool>(MaterialPageRoute(builder: (_) => const FaceEnrollScreen()));
    return saved ?? false;
  }

  @override
  ConsumerState<FaceEnrollScreen> createState() => _FaceEnrollScreenState();
}

class _FaceEnrollScreenState extends ConsumerState<FaceEnrollScreen> {
  // Turning is part of the plan, so allow a little more than at unlock.
  final _scanner = FaceScanner(maxTurn: 24);
  final _samples = <List<double>>[];
  _Step _step = _Step.starting;
  FaceIssue? _issue;
  String? _error;
  DateTime _lastSample = DateTime.fromMillisecondsSinceEpoch(0);
  bool _sawOpenEyes = false;

  static const _straightSamples = 3;
  static const _totalSamples = 6;
  static const _sampleGap = Duration(milliseconds: 350);

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _step = _Step.starting;
      _error = null;
      _samples.clear();
      _sawOpenEyes = false;
    });
    try {
      await _scanner.start(_onReading);
      if (mounted) setState(() => _step = _Step.straight);
    } on FaceCameraUnavailable catch (e) {
      if (mounted) {
        setState(() {
          _step = _Step.failed;
          _error = e.message;
        });
      }
    }
  }

  void _onReading(FaceReading reading) {
    if (!mounted) return;
    switch (_step) {
      case _Step.straight || _Step.turning:
        setState(() => _issue = reading.issue);
        final now = DateTime.now();
        if (!reading.usable || now.difference(_lastSample) < _sampleGap) {
          return;
        }
        _lastSample = now;
        HapticFeedback.selectionClick();
        setState(() {
          _samples.add(reading.embedding!);
          if (_samples.length >= _totalSamples) {
            _step = _Step.blink;
          } else if (_samples.length >= _straightSamples) {
            _step = _Step.turning;
          }
        });
      case _Step.blink:
        final eyes = reading.eyesOpen;
        if (eyes == null) return;
        if (eyes > 0.7) _sawOpenEyes = true;
        if (_sawOpenEyes && eyes < 0.25) _finish();
      case _Step.starting || _Step.done || _Step.failed:
        break;
    }
  }

  Future<void> _finish() async {
    setState(() => _step = _Step.done);
    HapticFeedback.mediumImpact();
    await ref
        .read(faceTemplateStoreProvider)
        .save(FaceTemplate.fromSamples(_samples));
    await _scanner.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (_step) {
      _Step.starting => ('Getting ready', 'Opening the front camera…'),
      _Step.straight => (
        'Look straight at your phone',
        FacePrompts.issue(_issue) ??
            'Hold still, with your face in the circle.',
      ),
      _Step.turning => (
        'Now turn your head a little',
        FacePrompts.issue(_issue, allowTurn: true) ??
            'Slowly to the left and right, still looking at the screen.',
      ),
      _Step.blink => (
        'Blink once',
        'That proves it’s really you, not a photo.',
      ),
      _Step.done => ('Face unlock is ready', 'Look at your phone to unlock.'),
      _Step.failed => ('Camera unavailable', _error ?? "Couldn't open it."),
    };

    return FaceScanScaffold(
      camera: _scanner.camera,
      title: title,
      message: message,
      progress: switch (_step) {
        _Step.starting || _Step.failed => 0,
        _Step.blink || _Step.done => 1,
        _ => _samples.length / _totalSamples,
      },
      tone: switch (_step) {
        _Step.done => FaceScanTone.success,
        _Step.failed => FaceScanTone.failure,
        _ => FaceScanTone.scanning,
      },
      onClose: () => Navigator.pop(context, false),
      footer: _step == _Step.failed
          ? PrimaryButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              onPressed: _start,
            )
          : null,
    );
  }
}
