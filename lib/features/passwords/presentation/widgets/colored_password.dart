import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Monospace password where digits and symbols are told apart by tone and
/// weight, so look-alike characters (0/O, 1/l) are easy to read when
/// typing it elsewhere.
class ColoredPassword extends StatelessWidget {
  const ColoredPassword(
    this.password, {
    super.key,
    this.fontSize = 16,
    this.textAlign = TextAlign.start,
    this.onDark = false,
  });

  final String password;
  final double fontSize;
  final TextAlign textAlign;
  final bool onDark;

  static final _digit = RegExp('[0-9]');
  static final _letter = RegExp('[a-zA-Z]');

  TextStyle _styleOf(String char) {
    final ink = onDark ? AppColors.onInk : AppColors.ink;
    if (_letter.hasMatch(char)) {
      return TextStyle(color: ink, fontWeight: FontWeight.w600);
    }
    if (_digit.hasMatch(char)) {
      return TextStyle(
        color: onDark ? AppColors.onInkMuted : AppColors.textSecondary,
        fontWeight: FontWeight.w700,
      );
    }
    // Symbols: boldest, so a stray "." or "," never hides.
    return TextStyle(color: ink, fontWeight: FontWeight.w900);
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          for (final char in password.characters)
            TextSpan(text: char, style: _styleOf(char)),
        ],
      ),
      textAlign: textAlign,
      style: TextStyle(
        fontFamily: AppTheme.monoFamily,
        fontSize: fontSize,
        letterSpacing: 1,
        height: 1.4,
      ),
    );
  }
}
