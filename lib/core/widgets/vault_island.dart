import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// How long an Undo stays offered. Anything that finalises a delete must
/// wait at least this long (see `MemoriesController`).
const undoWindow = Duration(seconds: 5);

/// What kind of news the island carries; sets its icon and timing.
enum IslandTone { success, error, info, copied, deleted }

/// Feedback at the top of the screen, Dynamic Island style: a small black
/// pill that springs open with the message and folds away again.
///
/// Callable from anywhere, even after the screen that triggered it has
/// closed, because it lives above every route (see [IslandHost]).
abstract final class VaultIsland {
  static final _current = ValueNotifier<IslandMessage?>(null);
  static int _nextId = 0;

  /// [tone] is worked out from the message when left out: an Undo means a
  /// delete, "Couldn't…" an error, "…copied" a copy, anything else success.
  static void show(
    String message, {
    IslandTone? tone,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final resolved = tone ?? _toneFor(message, hasAction: actionLabel != null);
    _current.value = IslandMessage._(
      id: _nextId++,
      text: message,
      tone: resolved,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: actionLabel != null
          ? undoWindow
          : resolved == IslandTone.error
          ? const Duration(milliseconds: 3800)
          : const Duration(milliseconds: 2600),
    );
  }

  /// Hides the island, or only message [id] if it's still the one showing.
  static void dismiss([int? id]) {
    if (id == null || _current.value?.id == id) _current.value = null;
  }

  static IslandTone _toneFor(String message, {required bool hasAction}) {
    final m = message.toLowerCase();
    if (hasAction) return IslandTone.deleted;
    if (m.startsWith("couldn't") ||
        m.startsWith("can't") ||
        m.startsWith('too ') ||
        m.contains('failed') ||
        m.contains("couldn't")) {
      return IslandTone.error;
    }
    if (m.contains('copied')) return IslandTone.copied;
    return IslandTone.success;
  }
}

class IslandMessage {
  const IslandMessage._({
    required this.id,
    required this.text,
    required this.tone,
    required this.duration,
    this.actionLabel,
    this.onAction,
  });

  final int id;
  final String text;
  final IslandTone tone;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Hosts the island above [child] (the whole app, below the router).
class IslandHost extends StatelessWidget {
  const IslandHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [child, const _Island()]);
  }
}

class _Island extends StatefulWidget {
  const _Island();

  @override
  State<_Island> createState() => _IslandState();
}

class _IslandState extends State<_Island> with SingleTickerProviderStateMixin {
  IslandMessage? _message;

  /// On screen at all (fades and lifts away when false).
  bool _visible = false;

  /// Unfolded to show the message, rather than the resting pill.
  bool _open = false;
  Timer? _timer;
  late final _countdown = AnimationController(vsync: this);

  static const _morph = Duration(milliseconds: 460);

  @override
  void initState() {
    super.initState();
    VaultIsland._current.addListener(_onChanged);
  }

  @override
  void dispose() {
    VaultIsland._current.removeListener(_onChanged);
    _timer?.cancel();
    _countdown.dispose();
    super.dispose();
  }

  void _onChanged() {
    final next = VaultIsland._current.value;
    _timer?.cancel();
    if (next == null) {
      _close();
      return;
    }

    final appearing = !_visible;
    HapticFeedback.selectionClick();
    setState(() {
      _message = next;
      _visible = true;
      // Start as the resting pill, so it can spring open next frame.
      if (appearing) _open = false;
    });
    if (appearing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _message?.id == next.id) setState(() => _open = true);
      });
    }
    _countdown
      ..duration = next.duration
      ..forward(from: 0);
    _timer = Timer(next.duration, () => VaultIsland.dismiss(next.id));
  }

  Future<void> _close() async {
    if (!_visible) return;
    setState(() => _open = false);
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (mounted && VaultIsland._current.value == null) {
      setState(() => _visible = false);
    }
  }

  void _act() {
    final message = _message;
    if (message == null) return;
    HapticFeedback.mediumImpact();
    VaultIsland.dismiss(message.id);
    message.onAction?.call();
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    final top = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: top + 6,
      left: 16,
      right: 16,
      child: Align(
        alignment: Alignment.topCenter,
        child: IgnorePointer(
          ignoring: !_visible,
          child: AnimatedSlide(
            offset: _visible ? Offset.zero : const Offset(0, -0.8),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: message == null
                  ? const SizedBox.shrink()
                  : GestureDetector(
                      onTap: message.actionLabel == null
                          ? () => VaultIsland.dismiss(message.id)
                          : null,
                      onVerticalDragEnd: (details) {
                        if ((details.primaryVelocity ?? 0) < -80) {
                          VaultIsland.dismiss(message.id);
                        }
                      },
                      child: Semantics(
                        liveRegion: true,
                        label: message.text,
                        child: _Pill(
                          message: message,
                          open: _open,
                          morph: _morph,
                          countdown: _countdown,
                          onAction: _act,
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

/// The black capsule. Folded, it's a small pill; open, it sizes itself to
/// the message with a slight spring overshoot.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.message,
    required this.open,
    required this.morph,
    required this.countdown,
    required this.onAction,
  });

  final IslandMessage message;
  final bool open;
  final Duration morph;
  final Animation<double> countdown;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasAction = message.actionLabel != null;

    final content = Padding(
      padding: EdgeInsets.fromLTRB(8, 8, hasAction ? 8 : 18, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToneBadge(key: ValueKey(message.id), tone: message.tone),
          const SizedBox(width: 11),
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                message.text,
                key: ValueKey(message.id),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.onInk,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ),
          if (hasAction) ...[
            const SizedBox(width: 12),
            _ActionChip(label: message.actionLabel!, onTap: onAction),
          ],
        ],
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.inkGradient,
            borderRadius: BorderRadius.circular(28),
            // A hairline keeps it crisp over dark cards.
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: AnimatedSize(
            duration: morph,
            reverseDuration: const Duration(milliseconds: 260),
            curve: open ? Curves.easeOutBack : Curves.easeInCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Stack(
                    children: [
                      content,
                      if (hasAction)
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 3,
                          child: _Countdown(progress: countdown),
                        ),
                    ],
                  )
                : const SizedBox(width: 112, height: 36),
          ),
        ),
      ),
    );
  }
}

/// Icon in a small disc, popping in with each new message.
class _ToneBadge extends StatelessWidget {
  const _ToneBadge({super.key, required this.tone});

  final IslandTone tone;

  @override
  Widget build(BuildContext context) {
    final (icon, fill, glyph) = switch (tone) {
      IslandTone.success => (
        Icons.check_rounded,
        AppColors.success,
        AppColors.onInk,
      ),
      IslandTone.error => (
        Icons.priority_high_rounded,
        AppColors.danger,
        AppColors.onInk,
      ),
      IslandTone.deleted => (
        Icons.delete_outline_rounded,
        Colors.white.withValues(alpha: 0.12),
        AppColors.onInk,
      ),
      IslandTone.copied => (
        Icons.content_copy_rounded,
        Colors.white.withValues(alpha: 0.12),
        AppColors.onInk,
      ),
      IslandTone.info => (
        Icons.info_outline_rounded,
        Colors.white.withValues(alpha: 0.12),
        AppColors.onInk,
      ),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
        child: Icon(icon, size: 18, color: glyph),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.onInk,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

/// Thin line under an Undo that runs out with the offer.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: 1 - progress.value,
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}
