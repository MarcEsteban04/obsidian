import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'empty_state.dart';

/// Large title + subtitle at the top of a vault section tab.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.headlineMedium?.copyWith(fontSize: 34)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Frame for a vault section that has no content yet: header plus an
/// inviting empty state.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(title: title, subtitle: subtitle),
              Expanded(
                child: Center(
                  child: EmptyState(
                    icon: icon,
                    color: color,
                    title: emptyTitle,
                    message: emptyMessage,
                    hint: 'Tap the + button to add one',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.navClearance),
            ],
          ),
        ),
      ),
    );
  }
}
