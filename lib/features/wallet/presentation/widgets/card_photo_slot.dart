import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/card_photo.dart';
import 'card_face.dart';

/// One side of a card in the editor: an empty frame to tap, or the photo
/// with a button to take it off.
class CardPhotoSlot extends StatelessWidget {
  const CardPhotoSlot({
    super.key,
    required this.label,
    required this.photo,
    required this.onPick,
    required this.onRemove,
    this.scanning = false,
  });

  final String label;
  final CardPhoto? photo;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  /// Obsidia is reading the photo: a light sweeps over it.
  final bool scanning;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final photo = this.photo;
    final radius = BorderRadius.circular(18);

    final Widget body = switch (photo) {
      null => Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            const Icon(
              Icons.add_a_photo_outlined,
              color: AppColors.ink,
              size: 22,
            ),
            Text(
              label,
              style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      PickedCardPhoto(:final bytes) => ClipRRect(
        borderRadius: radius,
        child: Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
      ),
      SavedCardPhoto(:final fileId) => ClipRRect(
        borderRadius: radius,
        child: CardPhotoImage(fileId: fileId),
      ),
    };

    return Semantics(
      button: true,
      label: photo == null ? 'Add the $label' : 'Change the $label',
      child: Pressable(
        onTap: onPick,
        child: AspectRatio(
          aspectRatio: CardFace.aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              body,
              if (photo != null && scanning)
                ClipRRect(borderRadius: radius, child: const _ScanSweep()),
              if (photo != null) ...[
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: _Tag(label),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: AppColors.ink,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: Tooltip(
                        message: 'Remove the $label',
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.onInk,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: AppColors.ink,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.onInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A bright line sweeping up and down a dimmed photo while it's read.
class _ScanSweep extends StatefulWidget {
  const _ScanSweep();

  @override
  State<_ScanSweep> createState() => _ScanSweepState();
}

class _ScanSweepState extends State<_ScanSweep>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.35),
      child: AnimatedBuilder(
        animation: _sweep,
        builder: (context, _) {
          final y = Curves.easeInOut.transform(_sweep.value) * 2 - 1;
          return Align(
            alignment: Alignment(0, y),
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: AppColors.onInk,
              ),
            ),
          );
        },
      ),
    );
  }
}
