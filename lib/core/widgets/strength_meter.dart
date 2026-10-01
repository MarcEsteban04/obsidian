import 'package:flutter/material.dart';

import '../security/password_strength.dart';
import '../theme/app_colors.dart';

/// Four-segment bar that fills and recolours with password strength.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrength.of(password);
    final filled = strength.index + 1;

    return Semantics(
      label: 'Password strength: ${strength.label}',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: Row(
              spacing: 5,
              children: [
                for (var i = 0; i < PasswordStrength.values.length; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: i < filled
                            ? strength.color
                            : AppColors.surfaceHighlight,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 52,
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 260),
              style: Theme.of(context).textTheme.labelMedium!
                  .copyWith(color: strength.color, fontWeight: FontWeight.w800),
              child: Text(strength.label, textAlign: TextAlign.right),
            ),
          ),
        ],
      ),
    );
  }
}
