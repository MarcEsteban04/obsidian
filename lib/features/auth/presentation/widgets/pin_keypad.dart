import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Numeric keypad: 1–9, then [leading] · 0 · backspace.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.showBackspace = true,
    this.leading,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool showBackspace;
  final bool enabled;

  /// Optional action in the bottom-left slot, e.g. a biometric button.
  final Widget? leading;

  static const keySize = 76.0;

  @override
  Widget build(BuildContext context) {
    Widget digit(String value) =>
        _DigitKey(value: value, onTap: enabled ? () => onDigit(value) : null);

    Widget row(List<Widget> keys) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: keys,
      ),
    );

    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.4,
      duration: const Duration(milliseconds: 200),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([digit('1'), digit('2'), digit('3')]),
          row([digit('4'), digit('5'), digit('6')]),
          row([digit('7'), digit('8'), digit('9')]),
          row([
            SizedBox.square(dimension: keySize, child: leading),
            digit('0'),
            SizedBox.square(
              dimension: keySize,
              child: AnimatedOpacity(
                opacity: showBackspace ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: PinKeypadIconKey(
                  icon: Icons.backspace_outlined,
                  tooltip: 'Delete',
                  onTap: enabled && showBackspace ? onBackspace : null,
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.value, required this.onTap});

  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: PinKeypad.keySize,
      child: Material(
        color: AppColors.surfaceRaised.withValues(alpha: 0.7),
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          child: Center(
            child: Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

/// Borderless round key for secondary actions (backspace, biometrics).
class PinKeypadIconKey extends StatelessWidget {
  const PinKeypadIconKey({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.textSecondary,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: Semantics(
          button: true,
          label: tooltip,
          child: Icon(icon, color: color, size: 28),
        ),
      ),
    );
  }
}
