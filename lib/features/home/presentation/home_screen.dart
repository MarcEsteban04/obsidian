import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/obsidian_mark.dart';
import '../../auth/application/auth_controller.dart';

/// Landing screen after unlock. Placeholder until the vault sections exist.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _sections = [
    (icon: Icons.link_rounded, color: AppColors.links, title: 'Links'),
    (
      icon: Icons.photo_library_rounded,
      color: AppColors.memories,
      title: 'Memories',
    ),
    (
      icon: Icons.key_rounded,
      color: AppColors.credentials,
      title: 'Credentials',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.page,
        title: const Row(
          children: [
            ObsidianMark(size: 28, glow: false),
            SizedBox(width: AppSpacing.md),
            Text('Obsidian'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Lock vault',
            onPressed: ref.read(authControllerProvider.notifier).lock,
            icon: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text('Your vault', style: text.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Unlocked and ready.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),
          for (final s in _sections) ...[
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: s.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(s.icon, color: s.color),
                ),
                title: Text(s.title, style: text.titleMedium),
                trailing: Text(
                  'Coming soon',
                  style: text.labelMedium?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}
