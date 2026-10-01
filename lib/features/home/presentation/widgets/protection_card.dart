import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/application/auto_lock_options.dart';

/// Checklist of the vault's live protections, with the biometric toggle.
class ProtectionCard extends StatelessWidget {
  const ProtectionCard({
    super.key,
    required this.biometricsEnabled,
    required this.biometricsAvailable,
    required this.onBiometricsChanged,
    required this.autoLockAfter,
  });

  final bool biometricsEnabled;
  final bool biometricsAvailable;
  final ValueChanged<bool> onBiometricsChanged;
  final Duration autoLockAfter;

  @override
  Widget build(BuildContext context) {
    const divider = Divider(indent: 70, endIndent: 16, height: 1);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: AppColors.surface.withValues(alpha: 0.88),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          const _ProtectionRow(
            icon: Icons.password_rounded,
            title: 'PIN lock',
            subtitle: '6 digits, salted and hashed',
            on: true,
            trailing: _Check(),
          ),
          divider,
          _ProtectionRow(
            icon: Icons.fingerprint_rounded,
            title: 'Biometric unlock',
            subtitle: !biometricsAvailable
                ? 'Not set up on this device'
                : biometricsEnabled
                ? 'On for faster unlocks'
                : 'Off, PIN only',
            on: biometricsEnabled,
            trailing: Switch(
              value: biometricsEnabled,
              onChanged: biometricsAvailable ? onBiometricsChanged : null,
            ),
          ),
          divider,
          _ProtectionRow(
            icon: Icons.timer_outlined,
            title: 'Auto-lock',
            subtitle: AutoLockOptions.label(autoLockAfter),
            on: true,
            trailing: const _Check(),
          ),
          divider,
          const _ProtectionRow(
            icon: Icons.cloud_off_rounded,
            title: 'Offline only',
            subtitle: 'Nothing ever leaves this phone',
            on: true,
            trailing: _Check(),
          ),
        ],
      ),
    );
  }
}

class _ProtectionRow extends StatelessWidget {
  const _ProtectionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.on,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool on;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = on ? AppColors.success : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: color.withValues(alpha: 0.13),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.success.withValues(alpha: 0.14),
      ),
      child: const Icon(
        Icons.check_rounded,
        size: 17,
        color: AppColors.success,
      ),
    );
  }
}
