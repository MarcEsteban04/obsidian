import 'package:flutter/material.dart';

/// Obsidian palette — volcanic glass lit from within by Guardian violet.
abstract final class AppColors {
  // Surfaces, from deepest to most raised. Faintly violet-tinted blacks.
  static const background = Color(0xFF07060B);
  static const surface = Color(0xFF121019);
  static const surfaceRaised = Color(0xFF1A1724);
  static const surfaceHighlight = Color(0xFF231F30);
  static const border = Color(0xFF2B2638);

  // Text.
  static const textPrimary = Color(0xFFF4F2FA);
  static const textSecondary = Color(0xFFA6A1B8);
  static const textMuted = Color(0xFF686377);

  // Brand accent, matched to the Guardian mascot's glow.
  static const accent = Color(0xFF9061F9);
  static const accentBright = Color(0xFFC0A6FF);
  static const accentDeep = Color(0xFF6A3DF0);
  static const magenta = Color(0xFFC26BFF);
  static const onAccent = Colors.white;

  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFA47CFF), accentDeep],
  );

  // Section accents — each vault area has its own hue.
  static const links = Color(0xFF5CC8FF);
  static const memories = Color(0xFFFF8FB1);
  static const passwords = Color(0xFFA98BFF);

  /// Starred items.
  static const favorite = Color(0xFFFFC46B);

  // Feedback.
  static const danger = Color(0xFFFF5C70);
  static const success = Color(0xFF3DDC97);
}
