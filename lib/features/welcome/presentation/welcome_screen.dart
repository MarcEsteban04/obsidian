import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/aurora_background.dart';
import '../../../core/widgets/glass_panel.dart';
import '../../../core/widgets/glow_button.dart';
import '../../../core/widgets/obsidian_mark.dart';
import '../../../core/widgets/reveal.dart';
import 'vault_pillars.dart';
import 'widgets/guardian_hero.dart';
import 'widgets/pillar_chips.dart';
import 'widgets/pillar_headline.dart';

/// First-run introduction: the Guardian mascot over a living aurora, and a
/// glass panel that cycles through what the vault protects.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  static const _cycleEvery = Duration(milliseconds: 2800);

  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  int _pillar = 0;
  Timer? _cycle;

  @override
  void initState() {
    super.initState();
    _restartCycle();
  }

  @override
  void dispose() {
    _cycle?.cancel();
    _entrance.dispose();
    super.dispose();
  }

  void _restartCycle() {
    _cycle?.cancel();
    _cycle = Timer.periodic(_cycleEvery, (_) {
      setState(() => _pillar = (_pillar + 1) % vaultPillars.length);
    });
  }

  void _selectPillar(int index) {
    setState(() => _pillar = index);
    _restartCycle();
  }

  Widget _reveal(double start, Widget child) => Reveal(
    animation: _entrance,
    start: start,
    end: (start + 0.4).clamp(0, 1),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    final heroScale = _entrance.drive(
      CurveTween(curve: const Interval(0, 0.55, curve: Curves.easeOutBack)),
    );
    final heroFade = _entrance.drive(
      CurveTween(curve: const Interval(0, 0.35, curve: Curves.easeOut)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              _reveal(0.05, const _TopBar()),
              Expanded(
                child: FadeTransition(
                  opacity: heroFade,
                  child: ScaleTransition(
                    scale: heroScale.drive(Tween(begin: 0.7, end: 1)),
                    child: const GuardianHero(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: _reveal(
                  0.2,
                  GlassPanel(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _reveal(
                          0.32,
                          PillarHeadline(pillar: vaultPillars[_pillar]),
                        ),
                        const SizedBox(height: 14),
                        _reveal(
                          0.4,
                          Text(
                            'Links, photos and passwords in one private '
                            'vault, locked behind your PIN.',
                            style: text.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg + 4),
                        _reveal(
                          0.48,
                          PillarChips(
                            activeIndex: _pillar,
                            onSelected: _selectPillar,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        _reveal(
                          0.56,
                          GlowButton(
                            label: 'Get started',
                            onPressed: () => context.push(AppRoutes.setup),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _reveal(0.62, const _Footnote()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      child: Row(
        children: [
          const ObsidianMark(size: 26, glow: false),
          const SizedBox(width: 10),
          Text(
            'Obsidian',
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.success,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.success.withValues(alpha: 0.7),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'Offline vault',
                  style: text.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 14,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Text(
          'No account · No cloud · Just you',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
