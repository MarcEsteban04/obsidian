import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Frosted-glass numeric keypad: 1–9, then [leading] · 0 · backspace.
/// Long-press backspace to clear everything.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onClear,
    this.showBackspace = true,
    this.leading,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onClear;
  final bool showBackspace;
  final bool enabled;

  /// Optional action in the bottom-left slot, e.g. a biometric button.
  final Widget? leading;

  static const _gap = 14.0;
  static const keyHeight = 64.0;

  static const _letters = {
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final keyWidth = math.min((constraints.maxWidth - _gap * 2) / 3, 100.0);
        final size = Size(keyWidth, keyHeight);

        Widget digit(String value) => _GlassKey(
          size: size,
          onTap: enabled ? () => onDigit(value) : null,
          child: _DigitLabel(digit: value, letters: _letters[value]),
        );

        Widget row(List<Widget> keys) => Padding(
          padding: const EdgeInsets.only(bottom: _gap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: _gap,
            children: keys,
          ),
        );

        return AnimatedOpacity(
          opacity: enabled ? 1 : 0.35,
          duration: const Duration(milliseconds: 200),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row([digit('1'), digit('2'), digit('3')]),
              row([digit('4'), digit('5'), digit('6')]),
              row([digit('7'), digit('8'), digit('9')]),
              row([
                SizedBox.fromSize(size: size, child: leading),
                digit('0'),
                SizedBox.fromSize(
                  size: size,
                  child: AnimatedOpacity(
                    opacity: showBackspace ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: PinKeypadAction(
                      icon: Icons.backspace_outlined,
                      label: 'Delete',
                      onTap: enabled && showBackspace ? onBackspace : null,
                      onLongPress: enabled && showBackspace ? onClear : null,
                    ),
                  ),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }
}

class _DigitLabel extends StatelessWidget {
  const _DigitLabel({required this.digit, this.letters});

  final String digit;
  final String? letters;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          digit,
          style: text.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        if (letters != null)
          Text(
            letters!,
            style: text.labelSmall?.copyWith(
              color: AppColors.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              height: 1.2,
            ),
          ),
      ],
    );
  }
}

/// Squircle glass key that sinks and lights up violet while pressed.
class _GlassKey extends StatefulWidget {
  const _GlassKey({
    required this.size,
    required this.onTap,
    required this.child,
  });

  final Size size;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_GlassKey> createState() => _GlassKeyState();
}

class _GlassKeyState extends State<_GlassKey> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: onTap == null ? null : (_) => _setPressed(true),
      onTapUp: onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: widget.size.width,
          height: widget.size.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _pressed
                  ? [
                      AppColors.accent.withValues(alpha: 0.32),
                      AppColors.accentDeep.withValues(alpha: 0.22),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.07),
                      Colors.white.withValues(alpha: 0.025),
                    ],
            ),
            border: Border.all(
              color: _pressed
                  ? AppColors.accentBright.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: _pressed ? 0.4 : 0),
                blurRadius: 22,
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Borderless key for secondary actions (backspace, biometrics).
class PinKeypadAction extends StatelessWidget {
  const PinKeypadAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.color = AppColors.textSecondary,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          onLongPress: onLongPress == null
              ? null
              : () {
                  HapticFeedback.heavyImpact();
                  onLongPress!();
                },
          child: Center(child: Icon(icon, color: color, size: 28)),
        ),
      ),
    );
  }
}
