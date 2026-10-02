import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_sheet.dart';
import 'pressable.dart';

/// "Are you sure?" before anything is deleted (or leaves the vault): a
/// warning orb that gives one shake, the question, a preview of exactly
/// what it affects, and a clear action beside Cancel. Resolves to true
/// only on confirm.
class ConfirmSheet extends StatefulWidget {
  const ConfirmSheet({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.icon,
    this.preview,
    this.undoable = false,
    this.destructive = true,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final IconData icon;

  /// What's about to go, e.g. a [ConfirmPreview] of the item.
  final Widget? preview;

  /// Mentions it can be restored from Recently deleted.
  final bool undoable;

  /// Red for deleting; ink for other "are you sure"s (e.g. exporting).
  final bool destructive;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
    IconData icon = Icons.delete_outline_rounded,
    Widget? preview,
    bool undoable = false,
    bool destructive = true,
  }) async {
    HapticFeedback.selectionClick();
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (_) => ConfirmSheet(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        icon: icon,
        preview: preview,
        undoable: undoable,
        destructive: destructive,
      ),
    );
    return confirmed ?? false;
  }

  @override
  State<ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<ConfirmSheet>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void initState() {
    super.initState();
    // One shake once the sheet has settled, to say "careful".
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted) _shake.forward();
    });
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return AppSheet(
      children: [
        Center(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final angle = math.sin(t * math.pi * 6) * (1 - t) * 0.22;
              return Transform.rotate(angle: angle, child: child);
            },
            child: _WarningOrb(
              icon: widget.icon,
              color: widget.destructive ? AppColors.danger : AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        SizedBox(
          width: double.infinity,
          child: Text(
            widget.title,
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(height: 1.2),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: Text(
            widget.message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
        if (widget.preview != null) ...[
          const SizedBox(height: AppSpacing.lg + 4),
          widget.preview!,
        ],
        if (widget.undoable) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              const Icon(
                Icons.restore_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              Text(
                'Kept in Recently deleted for 30 days',
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _SheetButton(
                label: 'Cancel',
                onTap: () => Navigator.pop(context, false),
              ),
            ),
            Expanded(
              child: _SheetButton(
                label: widget.confirmLabel,
                color: widget.destructive ? AppColors.danger : AppColors.ink,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.pop(context, true);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Icon in a soft tinted disc, ringed like a ripple.
class _WarningOrb extends StatelessWidget {
  const _WarningOrb({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.06),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.1),
        ),
        child: Icon(icon, size: 28, color: color),
      ),
    );
  }
}

/// The item about to be deleted, as a compact card.
class ConfirmPreview extends StatelessWidget {
  const ConfirmPreview({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AppColors.surface,
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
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

/// Square-ish icon tile for previews without a picture.
class ConfirmIconTile extends StatelessWidget {
  const ConfirmIconTile({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppColors.background,
      ),
      child: Icon(icon, size: 21, color: AppColors.ink),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, required this.onTap, this.color});

  final String label;
  final VoidCallback onTap;

  /// Fill of the main action; null for the plain Cancel style.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          color: color ?? AppColors.surface,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: color == null ? AppColors.ink : AppColors.onInk,
          ),
        ),
      ),
    );
  }
}
