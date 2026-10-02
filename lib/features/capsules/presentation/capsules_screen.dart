import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_page.dart';
import '../application/capsules_controller.dart';
import '../domain/capsule.dart';
import 'widgets/capsule_card.dart';

/// Time capsules: ready ones first, then sealed (soonest first), then
/// the ones already opened.
class CapsulesScreen extends ConsumerStatefulWidget {
  const CapsulesScreen({super.key});

  @override
  ConsumerState<CapsulesScreen> createState() => _CapsulesScreenState();
}

class _CapsulesScreenState extends ConsumerState<CapsulesScreen> {
  // Countdowns move on, and a capsule can become ready while you watch.
  late final Timer _ticker = Timer.periodic(
    const Duration(seconds: 30),
    (_) => setState(() {}),
  );

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(capsulesControllerProvider);
    final capsules = async.value ?? const <Capsule>[];
    final now = DateTime.now();
    List<Capsule> inState(CapsuleState s) => [
      for (final c in capsules)
        if (c.stateAt(now) == s) c,
    ];
    final ready = inState(CapsuleState.ready);
    final sealed = inState(CapsuleState.sealed);
    final opened = inState(CapsuleState.opened)
      ..sort((a, b) => b.openedAt!.compareTo(a.openedAt!));

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                      CircleIconButton(
                        icon: Icons.add_rounded,
                        tooltip: 'New time capsule',
                        onPressed: () => context.push(AppRoutes.capsuleNew),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Time capsules',
                    subtitle: sealed.isEmpty
                        ? 'Seal a memory for your future self.'
                        : '${sealed.length} sealed, waiting for their day.',
                  ),
                ),
              ),
              if (async.isLoading && async.value == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.ink),
                  ),
                )
              else if (capsules.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.navClearance,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const EmptyState(
                          icon: Icons.hourglass_top_rounded,
                          color: AppColors.ink,
                          title: 'No capsules yet',
                          message:
                              'Write a letter, add some photos, and pick a '
                              "day. Until then it's sealed, even from you.",
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PrimaryButton(
                          label: 'Seal your first capsule',
                          icon: Icons.add_rounded,
                          onPressed: () => context.push(AppRoutes.capsuleNew),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                ..._section('Ready to open', ready, now),
                ..._section('Sealed', sealed, now),
                ..._section('Opened', opened, now),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.navClearance),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<Capsule> capsules, DateTime now) {
    if (capsules.isEmpty) return const [];
    final text = Theme.of(context).textTheme;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xl,
          AppSpacing.page,
          AppSpacing.md,
        ),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Text(
                title,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '${capsules.length}',
                style: text.labelLarge?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        sliver: SliverList.separated(
          itemCount: capsules.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => CapsuleCard(
            capsule: capsules[i],
            now: now,
            onTap: () => context.push(AppRoutes.capsuleView(capsules[i].id!)),
          ),
        ),
      ),
    ];
  }
}
