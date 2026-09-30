import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ambient_background.dart';
import '../../../core/widgets/floating.dart';
import '../../../core/widgets/obsidian_mark.dart';
import '../../../core/widgets/reveal.dart';
import 'widgets/feature_row.dart';

/// First-run introduction to Obsidian, leading into PIN setup.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();

  static const _features = [
    (
      icon: Icons.link_rounded,
      color: AppColors.links,
      title: 'Links',
      description: "Save the links you can't afford to lose.",
    ),
    (
      icon: Icons.photo_library_rounded,
      color: AppColors.memories,
      title: 'Memories',
      description: 'Keep the photos that mean the most.',
    ),
    (
      icon: Icons.key_rounded,
      color: AppColors.credentials,
      title: 'Credentials',
      description: 'Accounts and passwords, locked tight.',
    ),
  ];

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Widget _reveal(double start, Widget child) => Reveal(
    animation: _entrance,
    start: start,
    end: (start + 0.45).clamp(0, 1),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(flex: 2),
                      _reveal(0, const Floating(child: ObsidianMark(size: 88))),
                      const SizedBox(height: AppSpacing.xxl),
                      _reveal(
                        0.1,
                        Text(
                          'OBSIDIAN',
                          style: text.labelMedium?.copyWith(
                            color: AppColors.accentBright,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _reveal(
                        0.15,
                        Text(
                          'Everything that matters,\nlocked away.',
                          style: text.displaySmall?.copyWith(height: 1.1),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _reveal(
                        0.2,
                        Text(
                          'Your links, memories and credentials in one '
                          'private vault that never leaves this phone.',
                          style: text.bodyLarge?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      for (final (i, f) in _features.indexed) ...[
                        _reveal(
                          0.3 + i * 0.08,
                          FeatureRow(
                            icon: f.icon,
                            color: f.color,
                            title: f.title,
                            description: f.description,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      const Spacer(flex: 3),
                      _reveal(
                        0.55,
                        FilledButton(
                          onPressed: () => context.push(AppRoutes.setup),
                          child: const Text('Get started'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _reveal(
                        0.55,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Private by design · stays on this device',
                              style: text.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
