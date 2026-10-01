import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/routes.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/memories_controller.dart';
import '../domain/memory_item.dart';
import 'widgets/add_memory_sheet.dart';
import 'widgets/caption_sheet.dart';

/// User actions on memories, shared by the grid, viewer and quick add.
abstract final class MemoryActions {
  static final _picker = ImagePicker();

  // Big enough for any phone screen and most prints; keeps files sane.
  static const _maxSide = 3840.0;
  static const _quality = 92;

  /// Asks for a source, picks photos and encrypts them into the vault.
  static Future<void> add(
    BuildContext context,
    WidgetRef ref, {
    bool goToTab = false,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final controller = ref.read(memoriesControllerProvider.notifier);

    final source = await AddMemorySheet.show(context);
    if (source == null) return;

    final List<XFile> files;
    try {
      files = await LockSuspension.during(
        () async => switch (source) {
          MemorySource.gallery => await _picker.pickMultiImage(
            maxWidth: _maxSide,
            maxHeight: _maxSide,
            imageQuality: _quality,
          ),
          MemorySource.camera => [
            ?await _picker.pickImage(
              source: ImageSource.camera,
              maxWidth: _maxSide,
              maxHeight: _maxSide,
              imageQuality: _quality,
            ),
          ],
        },
      );
    } on PlatformException {
      showVaultSnackBar(messenger, "Couldn't open the photo picker");
      return;
    }
    if (files.isEmpty) return;

    if (goToTab) router.go(AppRoutes.memories);
    final failed = await controller.importFiles(files);
    final added = files.length - failed;

    showVaultSnackBar(
      messenger,
      failed == 0
          ? '${_count(added)} added to the vault'
          : added == 0
          ? "Couldn't add ${files.length == 1 ? 'that photo' : 'those photos'}"
          : '${_count(added)} added · $failed failed',
    );
  }

  static Future<void> editCaption(
    BuildContext context,
    WidgetRef ref,
    MemoryItem item,
  ) async {
    final caption = await CaptionSheet.show(context, item.caption);
    if (caption == null) return;
    await ref
        .read(memoriesControllerProvider.notifier)
        .setCaption(item, caption);
  }

  /// Deletes right away and offers an undo, instead of a confirm dialog.
  static void delete(BuildContext context, WidgetRef ref, MemoryItem item) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(memoriesControllerProvider.notifier);
    HapticFeedback.mediumImpact();
    controller.delete(item);
    showVaultSnackBar(
      messenger,
      'Memory deleted',
      actionLabel: 'Undo',
      onAction: () async {
        if (!await controller.restore(item)) {
          showVaultSnackBar(messenger, 'Too late to undo that one');
        }
      },
    );
  }

  static String _count(int n) => '$n ${n == 1 ? 'memory' : 'memories'}';
}
