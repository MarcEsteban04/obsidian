import 'package:flutter/material.dart';

/// Obsidian palette — deep volcanic glass with iridescent accents.
abstract final class AppColors {
  // Surfaces, from deepest to most raised.
  static const background = Color(0xFF0A0A0F);
  static const surface = Color(0xFF121219);
  static const surfaceRaised = Color(0xFF1A1A23);
  static const surfaceHighlight = Color(0xFF23232E);
  static const border = Color(0xFF2A2A36);

  // Text.
  static const textPrimary = Color(0xFFF2F1F7);
  static const textSecondary = Color(0xFFA09EAF);
  static const textMuted = Color(0xFF63616F);

  // Brand accent.
  static const accent = Color(0xFF8B7CF6);
  static const accentBright = Color(0xFFB4A9FF);
  static const onAccent = Color(0xFF0A0A0F);

  // Section accents — each vault area has its own hue.
  static const links = Color(0xFF5CC8FF);
  static const memories = Color(0xFFFF8FB1);
  static const credentials = Color(0xFF9D8CFF);

  // Feedback.
  static const danger = Color(0xFFFF5C70);
  static const success = Color(0xFF3DDC97);
}
