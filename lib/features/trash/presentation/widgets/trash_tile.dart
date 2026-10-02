import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/relative_date.dart';
import '../../../../core/widgets/letter_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../files/domain/vault_file.dart';
import '../../../files/presentation/widgets/file_badge.dart';
import '../../../memories/domain/memory_item.dart';
import '../../../memories/presentation/widgets/memory_thumbnail.dart';
import '../../../links/domain/link_item.dart';
import '../../../passwords/domain/password_entry.dart';
import '../../../wallet/domain/wallet_card.dart';
import '../../../wallet/presentation/widgets/card_face.dart';
import '../../domain/trash_entry.dart';

/// Picture for a deleted item: its thumbnail, letter or kind icon.
class TrashLeading extends StatelessWidget {
  const TrashLeading({super.key, required this.entry, this.size = 46});

  final TrashEntry entry;
  final double size;

  static IconData iconFor(TrashKind kind) => switch (kind) {
    TrashKind.link => Icons.link_rounded,
    TrashKind.login => Icons.key_rounded,
    TrashKind.note => Icons.sticky_note_2_outlined,
    TrashKind.photo => Icons.photo_outlined,
    TrashKind.card => Icons.wallet_rounded,
    TrashKind.file => Icons.insert_drive_file_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    return switch (item) {
      MemoryItem(:final fileId) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: SizedBox.square(
          dimension: size,
          child: MemoryThumbnail(fileId: fileId),
        ),
      ),
      WalletCard(:final frontFileId?) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: SizedBox.square(
          dimension: size,
          child: CardPhotoImage(fileId: frontFileId),
        ),
      ),
      VaultFile(:final name) => FileBadge(name: name, size: size),
      LinkItem(:final host) => LetterAvatar(text: host, size: size),
      PasswordEntry(:final host, :final title) => LetterAvatar(
        text: host.isEmpty ? title : host,
        size: size,
      ),
      _ => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.3),
          color: AppColors.surface,
        ),
        child: Icon(
          iconFor(entry.kind),
          size: size * 0.46,
          color: AppColors.ink,
        ),
      ),
    };
  }
}

/// One row in Recently deleted, with a ring that runs down to erasure.
class TrashTile extends StatelessWidget {
  const TrashTile({
    super.key,
    required this.entry,
    required this.now,
    required this.onTap,
  });

  final TrashEntry entry;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = entry.daysLeftAt(now);

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            TrashLeading(entry: entry),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Deleted ${RelativeDate.inline(entry.deletedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            DaysLeftRing(days: days, remaining: entry.remainingAt(now)),
          ],
        ),
      ),
    );
  }
}

/// Days left before erasure, inside a ring that empties as they pass.
/// Turns red in the final three days.
class DaysLeftRing extends StatelessWidget {
  const DaysLeftRing({super.key, required this.days, required this.remaining});

  final int days;
  final double remaining;

  @override
  Widget build(BuildContext context) {
    final urgent = days <= 3;
    final color = urgent ? AppColors.danger : AppColors.ink;
    return Semantics(
      label: '$days ${days == 1 ? 'day' : 'days'} left',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 44,
        child: CustomPaint(
          painter: _RingPainter(remaining: remaining, color: color),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$days',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                    height: 1,
                  ),
                ),
                Text(
                  days == 1 ? 'day' : 'days',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 8.5,
                    color: AppColors.textMuted,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.remaining, required this.color});

  final double remaining;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas
      ..drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = AppColors.surfaceHighlight,
      )
      ..drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * remaining,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.remaining != remaining || old.color != color;
}
