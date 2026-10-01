import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../theme/app_colors.dart';

enum PasswordStrength {
  weak('Weak', AppColors.danger),
  fair('Fair', Color(0xFFFF9F6B)),
  good('Good', AppColors.favorite),
  strong('Strong', AppColors.success);

  const PasswordStrength(this.label, this.color);

  final String label;
  final Color color;

  /// Fill level for a strength meter, 0.25–1.
  double get level => (index + 1) / PasswordStrength.values.length;

  /// Estimates strength from length and character variety, then caps it
  /// for well-known passwords, repeats and simple sequences.
  static PasswordStrength of(String password) {
    if (password.isEmpty) return weak;

    var pool = 0;
    if (password.contains(RegExp('[a-z]'))) pool += 26;
    if (password.contains(RegExp('[A-Z]'))) pool += 26;
    if (password.contains(RegExp('[0-9]'))) pool += 10;
    if (password.contains(RegExp('[^a-zA-Z0-9]'))) pool += 33;

    var bits = password.length * (math.log(pool) / math.ln2);

    final unique = password.split('').toSet().length;
    if (unique / password.length < 0.5) bits *= 0.6;
    if (_isPredictable(password)) bits = math.min(bits, 20);

    if (bits < 36) return weak;
    if (bits < 60) return fair;
    if (bits < 80) return good;
    return strong;
  }

  static const _common = {
    'password',
    'passw0rd',
    '123456',
    '12345678',
    '123456789',
    'qwerty',
    'qwertyuiop',
    'abc123',
    'letmein',
    'welcome',
    'admin',
    'iloveyou',
    'monkey',
    'dragon',
    'football',
    'sunshine',
  };

  static bool _isPredictable(String password) {
    final lower = password.toLowerCase();
    if (_common.any(lower.contains)) return true;

    // Runs like "abcd" / "4321" covering most of the password.
    var run = 1;
    var longest = 1;
    for (var i = 1; i < lower.length; i++) {
      final step = lower.codeUnitAt(i) - lower.codeUnitAt(i - 1);
      run = step.abs() == 1 ? run + 1 : 1;
      longest = math.max(longest, run);
    }
    return longest >= lower.length * 0.7;
  }
}
