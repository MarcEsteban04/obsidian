import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/vault_island.dart';
import '../../memories/presentation/widgets/memory_masonry.dart';
import '../application/capsules_controller.dart';
import '../domain/capsule.dart';
import '../domain/capsule_time.dart';
import 'widgets/capsule_orb.dart';

/// One capsule. Sealed: a live countdown and nothing else. Ready: an
/// invitation to open it. Opened: the message and photos, revealed.
class CapsuleViewScreen extends ConsumerStatefulWidget {
  const CapsuleViewScreen({super.key, required this.capsuleId});

  final int capsuleId;

  @override
  ConsumerState<CapsuleViewScreen> createState() => _CapsuleViewScreenState();
}

class _CapsuleViewScreenState extends ConsumerState<CapsuleViewScreen>
    with SingleTickerProviderStateMixin {
  late final Timer _ticker = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  /// The orb's send-off as the capsule opens.
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _opening = false;

  @override
  void dispose() {
    _ticker.cancel();
    _burst.dispose();
    super.dispose();
  }

  Future<void> _open(Capsule capsule) async {
    setState(() => _opening = true);
    HapticFeedback.mediumImpact();
    await _burst.forward();
    final folder = await ref
        .read(capsulesControllerProvider.notifier)
        .open(capsule);
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() => _opening = false);
    VaultIsland.show(
      folder == null
          ? 'Capsule opened'
          : 'Capsule opened · photos added to Photos',
    );
  }

  Future<void> _delete(Capsule capsule, CapsuleState state) async {
    final photos = capsule.photoCount;
    final confirmed = await ConfirmSheet.show(
      context,
      title: 'Delete this capsule?',
      message: switch (state) {
        CapsuleState.opened =>
          photos == 0
              ? 'Its message goes.'
              : 'Its message goes. Its photos stay in Photos.',
        _ =>
          photos == 0
              ? "It's still sealed; its message goes unread."
              : "It's still sealed; its message and $photos "
                    '${photos == 1 ? 'photo go' : 'photos go'} unseen.',
      },
      undoable: true,
      preview: ConfirmPreview(
        leading: CapsuleOrb(
          state: state,
          progress: capsule.progressAt(DateTime.now()),
          size: 44,
        ),
        title: capsule.title,
        subtitle: state == CapsuleState.sealed
            ? 'Opens ${RelativeDate.full(capsule.unlockAt)}'
            : 'Time capsule',
      ),
    );
    if (!confirmed || !mounted) return;
    final controller = ref.read(capsulesControllerProvider.notifier);
    await controller.delete(capsule);
    if (mounted) context.pop();
    VaultIsland.show(
      'Capsule deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(capsule),
    );
  }

  @override
  Widget build(BuildContext context) {
    final capsule = ref
        .watch(capsulesControllerProvider)
        .value
        ?.where((c) => c.id == widget.capsuleId)
        .firstOrNull;
    if (capsule == null) {
      return const AppBackground(child: SizedBox.expand());
    }
    final now = DateTime.now();
    // Hold the ready face while the send-off plays.
    final state = _opening ? CapsuleState.ready : capsule.stateAt(now);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete capsule',
                      onPressed: () => _delete(capsule, state),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: animation.drive(
                        Tween(begin: const Offset(0, 0.04), end: Offset.zero),
                      ),
                      child: child,
                    ),
                  ),
                  child: state == CapsuleState.opened
                      ? _Opened(key: const ValueKey('opened'), capsule: capsule)
                      : _Waiting(
                          key: const ValueKey('waiting'),
                          capsule: capsule,
                          state: state,
                          now: now,
                          burst: _burst,
                        ),
                ),
              ),
              if (state == CapsuleState.ready)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  child: PrimaryButton(
                    label: _opening ? 'Opening…' : 'Open capsule',
                    icon: Icons.auto_awesome_rounded,
                    onPressed: _opening ? null : () => _open(capsule),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sealed or ready: the orb, the title and the countdown, never the
/// contents.
class _Waiting extends StatelessWidget {
  const _Waiting({
    super.key,
    required this.capsule,
    required this.state,
    required this.now,
    required this.burst,
  });

  final Capsule capsule;
  final CapsuleState state;
  final DateTime now;
  final Animation<double> burst;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ready = state == CapsuleState.ready;
    final photos = capsule.photoCount;
    final hasMessage = capsule.message.isNotEmpty;
    final inside = [
      if (hasMessage) 'a message',
      if (photos > 0) '$photos ${photos == 1 ? 'photo' : 'photos'}',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        Center(
          child: AnimatedBuilder(
            animation: burst,
            builder: (context, child) {
              final t = Curves.easeInBack.transform(burst.value);
              return Opacity(
                opacity: (1 - burst.value * 1.2).clamp(0, 1),
                child: Transform.scale(
                  scale: 1 + t * 0.5,
                  child: Transform.rotate(angle: t * math.pi / 8, child: child),
                ),
              );
            },
            // Settles in with a small turn, like a lid closing.
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (context, v, child) => Transform.scale(
                scale: 0.85 + 0.15 * v,
                child: Transform.rotate(angle: (1 - v) * -0.3, child: child),
              ),
              child: CapsuleOrb(
                state: state,
                progress: capsule.progressAt(now),
                size: 196,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          ready ? 'Ready to open' : 'Sealed',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            color: AppColors.textMuted,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          capsule.title,
          textAlign: TextAlign.center,
          style: text.headlineMedium?.copyWith(fontSize: 30, height: 1.15),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ready
              ? 'Sealed ${CapsuleTime.span(now.difference(capsule.createdAt))} '
                    'ago, on ${RelativeDate.full(capsule.createdAt, now: now)}. '
                    "It's time."
              : 'Sealed ${RelativeDate.full(capsule.createdAt, now: now)} · '
                    'opens ${RelativeDate.long(capsule.unlockAt)}',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        if (!ready) ...[
          const SizedBox(height: AppSpacing.xl),
          _Countdown(left: capsule.unlockAt.difference(now)),
        ],
        if (inside.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _Inside(
            label: 'Waiting inside: ${inside.join(' and ')}',
            photos: photos,
          ),
        ],
      ],
    );
  }
}

/// Days, hours, minutes and seconds left, each in its own tile.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final d = left.isNegative ? Duration.zero : left;
    final units = [
      (d.inDays, d.inDays == 1 ? 'day' : 'days'),
      (d.inHours % 24, 'hours'),
      (d.inMinutes % 60, 'min'),
      (d.inSeconds % 60, 'sec'),
    ];
    final text = Theme.of(context).textTheme;

    return Semantics(
      label: 'Opens in ${CapsuleTime.until(d, prefix: false)}',
      excludeSemantics: true,
      child: Row(
        spacing: 8,
        children: [
          for (final (value, unit) in units)
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: AppColors.surface,
                ),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: animation.drive(
                            Tween(
                              begin: const Offset(0, -0.3),
                              end: Offset.zero,
                            ),
                          ),
                          child: child,
                        ),
                      ),
                      child: Text(
                        '$value',
                        key: ValueKey(value),
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      unit,
                      style: text.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// What's waiting, without showing it: locked tiles in place of photos.
class _Inside extends StatelessWidget {
  const _Inside({required this.label, required this.photos});

  final String label;
  final int photos;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (photos > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                for (var i = 0; i < math.min(photos, 4); i++)
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppColors.surface,
                    ),
                    child: i == 3 && photos > 4
                        ? Center(
                            child: Text(
                              '+${photos - 3}',
                              style: text.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.lock_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The capsule revealed: when it was sealed and opened, the message, and
/// its photos.
class _Opened extends ConsumerWidget {
  const _Opened({super.key, required this.capsule});

  final Capsule capsule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final photos =
        ref.watch(capsulePhotosProvider(capsule.id!)).value ?? const [];
    final waited = capsule.openedAt!.difference(capsule.createdAt);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        Row(
          spacing: 12,
          children: [
            const CapsuleOrb(state: CapsuleState.opened, progress: 1, size: 44),
            Expanded(
              child: Text(
                'Sealed ${RelativeDate.full(capsule.createdAt)} · '
                'opened ${RelativeDate.inline(capsule.openedAt!)}\n'
                'Waited ${CapsuleTime.span(waited)}',
                style: text.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          capsule.title,
          style: text.headlineMedium?.copyWith(fontSize: 30, height: 1.15),
        ),
        if (capsule.message.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: AppColors.surface,
            ),
            child: SelectableText(
              capsule.message,
              style: text.bodyLarge?.copyWith(fontSize: 16.5, height: 1.6),
            ),
          ),
        ],
        if (photos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Text(
                'Photos',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '${photos.length}',
                style: text.labelLarge?.copyWith(color: AppColors.textMuted),
              ),
              const Spacer(),
              Text(
                'Also in Photos',
                style: text.labelMedium?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MemoryMasonry(
            items: photos,
            onTap: (item) => context.push(AppRoutes.memoryView(item.id!)),
          ),
        ],
      ],
    );
  }
}
