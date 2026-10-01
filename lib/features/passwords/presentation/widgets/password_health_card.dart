import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../application/password_health.dart';

/// At-a-glance security overview: saved, weak and reused counts.
class PasswordHealthCard extends StatelessWidget {
  const PasswordHealthCard({super.key, required this.health});

  final PasswordHealth health;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final healthy = health.attentionCount == 0;
    final tone = healthy ? AppColors.success : AppColors.danger;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.passwords.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(color: AppColors.passwords.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: tone.withValues(alpha: 0.14),
                ),
                child: Icon(
                  healthy
                      ? Icons.verified_user_rounded
                      : Icons.gpp_maybe_rounded,
                  size: 21,
                  color: tone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vault health',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      healthy
                          ? 'Every password looks solid.'
                          : '${health.attentionCount} '
                                '${health.attentionCount == 1 ? 'login needs' : 'logins need'} '
                                'attention.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(
                label: 'Saved',
                value: health.total,
                color: AppColors.textPrimary,
              ),
              const _Divider(),
              _Stat(
                label: 'Weak',
                value: health.weakCount,
                color: health.weakCount > 0
                    ? AppColors.danger
                    : AppColors.success,
              ),
              const _Divider(),
              _Stat(
                label: 'Reused',
                value: health.reusedCount,
                color: health.reusedCount > 0
                    ? AppColors.danger
                    : AppColors.success,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: text.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: text.labelMedium?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}
