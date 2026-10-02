import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../memories/application/memory_images.dart';
import '../../domain/wallet_card.dart';
import 'card_kind_icon.dart';
import 'expiry_pill.dart';

/// A card drawn at real card proportions. With a front photo, the photo
/// is the card; without one, a black card carries its details.
class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.card,
    required this.now,
    this.showPhoto = true,
  });

  /// ISO/IEC 7810 ID-1, the size of every bank card and most IDs.
  static const aspectRatio = 85.6 / 53.98;

  final WalletCard card;
  final DateTime now;

  /// False draws the designed face even when there's a photo (e.g. while
  /// the photo is shown elsewhere).
  final bool showPhoto;

  @override
  Widget build(BuildContext context) {
    final photo = showPhoto ? card.frontFileId : null;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photo == null)
              _Plain(kind: card.kind)
            else ...[
              CardPhotoImage(fileId: photo),
              // Keeps the white labels readable over any photo.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Color(0xCC000000), Color(0x00000000)],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 18),
              child: _Details(card: card, now: now, onPhoto: photo != null),
            ),
          ],
        ),
      ),
    );
  }
}

/// One side's photo on its own, at card proportions and full size.
class CardPhotoFrame extends StatelessWidget {
  const CardPhotoFrame({super.key, required this.fileId});

  final String fileId;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: CardFace.aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CardPhotoImage(fileId: fileId, full: true),
      ),
    );
  }
}

/// A card photo from the vault, decrypted (full size when [full]).
class CardPhotoImage extends ConsumerWidget {
  const CardPhotoImage({
    super.key,
    required this.fileId,
    this.full = false,
    this.fit = BoxFit.cover,
  });

  final String fileId;
  final bool full;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = full
        ? ref.watch(memoryFullImageProvider(fileId)).value ??
              ref.watch(memoryThumbnailProvider(fileId)).value
        : ref.watch(memoryThumbnailProvider(fileId)).value;
    if (bytes == null) return const ColoredBox(color: AppColors.inkSoft);
    return Image.memory(bytes, fit: fit, gaplessPlayback: true);
  }
}

class _Plain extends StatelessWidget {
  const _Plain({required this.kind});

  final CardKind kind;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.inkGradient),
      child: Stack(
        children: [
          // Oversized watermark of the card's kind.
          Positioned(
            right: -26,
            bottom: -34,
            child: Transform.rotate(
              angle: -0.25,
              child: Icon(
                CardKindIcon.of(kind),
                size: 168,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.card,
    required this.now,
    required this.onPhoto,
  });

  final WalletCard card;
  final DateTime now;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final number = card.maskedNumber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: Colors.white.withValues(alpha: 0.16),
              ),
              child: Icon(
                CardKindIcon.of(card.kind),
                size: 18,
                color: AppColors.onInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.onInk,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    card.kind.label.toUpperCase(),
                    maxLines: 1,
                    style: text.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.62),
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            ExpiryPill(card: card, now: now, onDark: true),
          ],
        ),
        const Spacer(),
        if (!onPhoto) ...[
          if (number.isNotEmpty)
            Text(
              number,
              style: text.titleLarge?.copyWith(
                color: AppColors.onInk,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.4,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          if (card.holder.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              card.holder.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelMedium?.copyWith(
                color: AppColors.onInkMuted,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
