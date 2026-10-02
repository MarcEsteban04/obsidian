import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../application/wallet_controller.dart';
import 'widgets/card_face.dart';

/// A card's photo as big as the screen allows, to hold up at a counter.
/// Turned sideways by default, since cards are wider than they are tall.
class CardShowScreen extends ConsumerStatefulWidget {
  const CardShowScreen({super.key, required this.cardId, this.back = false});

  final int cardId;
  final bool back;

  @override
  ConsumerState<CardShowScreen> createState() => _CardShowScreenState();
}

class _CardShowScreenState extends ConsumerState<CardShowScreen> {
  late bool _back = widget.back;
  bool _sideways = true;

  @override
  Widget build(BuildContext context) {
    final card = ref
        .watch(walletControllerProvider)
        .value
        ?.where((c) => c.id == widget.cardId)
        .firstOrNull;
    final fileId = card == null
        ? null
        : (_back ? card.backFileId : null) ?? card.frontFileId;
    final canFlip = card?.backFileId != null && card?.frontFileId != null;

    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: SafeArea(
          child: Stack(
            children: [
              if (fileId != null)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: canFlip
                        ? () {
                            HapticFeedback.selectionClick();
                            setState(() => _back = !_back);
                          }
                        : null,
                    child: InteractiveViewer(
                      maxScale: 5,
                      child: Center(
                        child: RotatedBox(
                          quarterTurns: _sideways ? 1 : 0,
                          child: CardPhotoImage(
                            key: ValueKey(fileId),
                            fileId: fileId,
                            full: true,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.page,
                right: AppSpacing.page,
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onDark: true,
                      onPressed: () => context.pop(),
                    ),
                    const Spacer(),
                    if (canFlip)
                      CircleIconButton(
                        icon: Icons.flip_rounded,
                        tooltip: _back ? 'Show the front' : 'Show the back',
                        onDark: true,
                        onPressed: () => setState(() => _back = !_back),
                      ),
                    CircleIconButton(
                      icon: Icons.screen_rotation_rounded,
                      tooltip: 'Turn',
                      onDark: true,
                      onPressed: () => setState(() => _sideways = !_sideways),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
