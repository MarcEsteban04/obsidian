import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Monospace password with digits and symbols tinted, so look-alike
/// characters (0/O, 1/l) are easy to tell apart when typing it elsewhere.
class ColoredPassword extends StatelessWidget {
  const ColoredPassword(
    this.password, {
    super.key,
    this.fontSize = 16,
    this.textAlign = TextAlign.start,
  });

  final String password;
  final double fontSize;
  final TextAlign textAlign;

  static final _digit = RegExp('[0-9]');
  static final _letter = RegExp('[a-zA-Z]');

  static Color _colorOf(String char) {
    if (_digit.hasMatch(char)) return AppColors.links;
    if (_letter.hasMatch(char)) return AppColors.textPrimary;
    return AppColors.memories;
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          for (final char in password.characters)
            TextSpan(
              text: char,
              style: TextStyle(color: _colorOf(char)),
            ),
        ],
      ),
      textAlign: textAlign,
      style: TextStyle(
        fontFamily: AppTheme.monoFamily,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        height: 1.4,
      ),
    );
  }
}
