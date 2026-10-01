import 'package:flutter/material.dart';

/// Obsidian palette — black ink on white paper.
///
/// Monochrome by design: greys carry hierarchy, red and green carry status,
/// and the purple Guardian mascot is the only brand colour.
abstract final class AppColors {
  // Paper: page and surfaces, from flattest to most raised.
  static const background = Colors.white;
  static const surface = Color(0xFFF6F6F6);
  static const surfaceRaised = Color(0xFFF0F0F0);
  static const surfaceHighlight = Color(0xFFE8E8E8);
  static const border = Color(0xFFE6E6E6);

  // Ink: text, icons and primary actions.
  static const ink = Color(0xFF0A0A0A);
  static const inkSoft = Color(0xFF262626);
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF666666);
  static const textMuted = Color(0xFFA3A3A3);

  /// Content placed on [ink] surfaces (buttons, nav, inverted cards).
  static const onInk = Colors.white;
  static const onInkMuted = Color(0xFF8C8C8C);

  /// The barely-there sheen on black buttons and the nav bar.
  static const inkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [inkSoft, ink],
  );

  // Status — the only colours besides the mascot.
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF1F9D55);
}
