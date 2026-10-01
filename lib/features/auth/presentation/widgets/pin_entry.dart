import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_spacing.dart';
import 'pin_dots.dart';
import 'pin_keypad.dart';

/// Returns `true` to accept the PIN, `false` to reject it (shake + clear).
typedef PinSubmit = Future<bool> Function(String pin);

/// PIN dots + keypad. Submits automatically once [length] digits are in.
///
/// Give it a new key to reset it (e.g. when moving to a new setup step).
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.onSubmit,
    this.length = pinLength,
    this.enabled = true,
    this.leading,
  });

  static const pinLength = 6;

  final PinSubmit onSubmit;
  final int length;
  final bool enabled;
  final Widget? leading;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  String _pin = '';
  bool _busy = false;
  bool _error = false;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _onDigit(String digit) async {
    if (_busy || _pin.length >= widget.length) return;
    setState(() => _pin += digit);
    if (_pin.length < widget.length) return;

    setState(() => _busy = true);
    final accepted = await widget.onSubmit(_pin);
    if (!mounted) return;

    if (!accepted) {
      HapticFeedback.heavyImpact();
      setState(() => _error = true);
      await _shake.forward(from: 0);
      if (!mounted) return;
    }
    setState(() {
      _pin = '';
      _busy = false;
      _error = false;
    });
  }

  void _onBackspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _onClear() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = '');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            // Damped sine: a quick, decaying side-to-side shake.
            final t = _shake.value;
            final dx = math.sin(t * math.pi * 6) * 14 * (1 - t);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: PinDots(
            length: widget.length,
            filled: _pin.length,
            error: _error,
            // Busy stays on through the error shake to block input; only
            // ripple while actually checking.
            busy: _busy && !_error,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl + 4),
        PinKeypad(
          enabled: widget.enabled,
          showBackspace: _pin.isNotEmpty,
          leading: widget.leading,
          onDigit: _onDigit,
          onBackspace: _onBackspace,
          onClear: _onClear,
        ),
      ],
    );
  }
}
