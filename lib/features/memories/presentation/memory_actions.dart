import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/routes.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/memories_controller.dart';
import '../application/memory_folders_controller.dart';
import '../domain/memory_folder.dart';
import '../domain/memory_item.dart';
import 'widgets/add_memory_sheet.dart';
import 'widgets/caption_sheet.dart';
import 'widgets/photo_stack.dart';
import 'widgets/folder_name_sheet.dart';
import 'widgets/move_to_folder_sheet.dart';

/// User actions on memories, shared by the grid, viewer and quick add.
abstract final class MemoryActions {
  static final _picker = ImagePicker();

  // Big enough for any phone screen and most prints; keeps files sane.
  static const _maxSide = 3840.0;
  static const _quality = 92;

  /// Asks for a source, picks photos and encrypts them into the vault,
  /// filing them in [folderId] when adding from inside a folder.
  static Future<void> add(
    BuildContext context,
    WidgetRef ref, {
    bool goToTab = false,
    int? folderId,
  }) async {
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
      VaultIsland.show("Couldn't open the photo picker");
      return;
    }
    if (files.isEmpty) return;

    if (goToTab) router.go(AppRoutes.memories);
    final failed = await controller.importFiles(files, folderId: folderId);
    final added = files.length - failed;

    VaultIsland.show(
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

  /// Asks which folder [item] should live in, creating one if wanted.
  static Future<bool> moveToFolder(
    BuildContext context,
    WidgetRef ref,
    MemoryItem item,
  ) => moveMany(context, ref, [item]);

  /// Asks which folder [items] should go to, creating one if wanted.
  /// Returns whether they moved.
  static Future<bool> moveMany(
    BuildContext context,
    WidgetRef ref,
    List<MemoryItem> items,
  ) async {
    final folderIds = {for (final m in items) m.folderId};
    final choice = await MoveToFolderSheet.show(
      context,
      currentFolderId: folderIds.length == 1
          ? folderIds.single
          : MoveToFolderSheet.mixed,
      count: items.length,
    );
    if (choice == null || !context.mounted) return false;

    final MemoryFolder? target;
    switch (choice) {
      case ExistingFolder(:final folderId):
        target = folderId == null
            ? null
            : ref.read(memoryFoldersControllerProvider.notifier).byId(folderId);
      case NewFolder():
        target = await createFolder(context, ref);
        if (target == null) return false;
    }

    final moving = items.where((m) => m.folderId != target?.id).toList();
    if (moving.isEmpty) return false;
    await ref
        .read(memoriesControllerProvider.notifier)
        .moveManyToFolder(moving, target?.id);
    final what = moving.length == 1 ? '' : '${_photos(moving.length)} ';
    VaultIsland.show(
      target == null
          ? 'Removed ${what}from folder'
          : 'Moved ${what}to ${target.name}',
    );
    return true;
  }

  /// Stars all of [items], or un-stars them if they're all starred already.
  static Future<void> favoriteMany(
    BuildContext context,
    WidgetRef ref,
    List<MemoryItem> items,
  ) async {
    final favorite = !items.every((m) => m.isFavorite);
    HapticFeedback.selectionClick();
    await ref
        .read(memoriesControllerProvider.notifier)
        .setFavoriteMany(items, favorite);
    VaultIsland.show(
      favorite
          ? '${_photos(items.length)} added to Favorites'
          : '${_photos(items.length)} removed from Favorites',
    );
  }

  /// Asks first, then deletes [items] with one undo for all of them.
  /// Returns whether they were deleted.
  static Future<bool> deleteMany(
    BuildContext context,
    WidgetRef ref,
    List<MemoryItem> items,
  ) async {
    final controller = ref.read(memoriesControllerProvider.notifier);
    final one = items.length == 1;
    final caption = one ? items.single.caption : '';
    final confirmed = await ConfirmSheet.show(
      context,
      title: one ? 'Delete this photo?' : 'Delete ${items.length} photos?',
      message: one
          ? 'It will be erased from the vault.'
          : 'They will be erased from the vault, and from any folders.',
      undoable: true,
      preview: ConfirmPreview(
        leading: PhotoStack(items: items),
        title: one
            ? (caption.isEmpty ? 'Photo' : caption)
            : _photos(items.length),
        subtitle: one
            ? RelativeDate.full(items.single.createdAt)
            : 'Selected in Photos',
      ),
    );
    if (!confirmed) return false;

    controller.deleteMany(items);
    VaultIsland.show(
      one ? 'Photo deleted' : '${_photos(items.length)} deleted',
      actionLabel: 'Undo',
      onAction: () async {
        if (await controller.restoreMany(items) < items.length) {
          VaultIsland.show(
            one ? 'Too late to undo that one' : "Some couldn't be brought back",
          );
        }
      },
    );
    return true;
  }

  static String _photos(int n) => '$n ${n == 1 ? 'photo' : 'photos'}';

  /// Names and creates a folder. Returns it, or null if cancelled.
  static Future<MemoryFolder?> createFolder(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final name = await FolderNameSheet.show(context);
    if (name == null || name.isEmpty) return null;
    return ref.read(memoryFoldersControllerProvider.notifier).create(name);
  }

  static Future<void> renameFolder(
    BuildContext context,
    WidgetRef ref,
    MemoryFolder folder,
  ) async {
    final name = await FolderNameSheet.show(context, initial: folder.name);
    if (name == null || name.isEmpty || name == folder.name) return;
    await ref
        .read(memoryFoldersControllerProvider.notifier)
        .rename(folder, name);
  }

  /// Confirms, then deletes the folder (its photos stay). Returns true if
  /// it was deleted.
  static Future<bool> deleteFolder(
    BuildContext context,
    WidgetRef ref,
    MemoryFolder folder,
  ) async {
    final photoCount = (ref.read(memoriesControllerProvider).value ?? [])
        .where((m) => m.folderId == folder.id)
        .length;
    final folders = ref.read(memoryFoldersControllerProvider.notifier);
    final confirmed = await ConfirmSheet.show(
      context,
      title: 'Delete this folder?',
      message: photoCount == 0
          ? "It's empty, so nothing else changes."
          : 'Only the folder goes. Its ${_photos(photoCount)} stay safe in '
                'your vault, unsorted.',
      icon: Icons.folder_delete_outlined,
      confirmLabel: 'Delete folder',
      preview: ConfirmPreview(
        leading: const ConfirmIconTile(icon: Icons.folder_rounded),
        title: folder.name,
        subtitle: _photos(photoCount),
      ),
    );
    if (!confirmed) return false;
    await folders.delete(folder);
    VaultIsland.show('Folder deleted');
    return true;
  }

  /// Album the saved copies land in, in the phone's gallery.
  static const _album = 'Obsidian';

  /// Copies [items] out of the vault into the phone's gallery, after
  /// saying plainly that the copies won't be protected.
  static Future<void> saveToGallery(
    BuildContext context,
    WidgetRef ref,
    List<MemoryItem> items,
  ) async {
    if (items.isEmpty) return;
    final store = ref.read(mediaStoreProvider);
    final one = items.length == 1;
    final caption = one ? items.single.caption : '';

    final confirmed = await ConfirmSheet.show(
      context,
      title: one ? 'Save to your phone?' : 'Save ${items.length} photos?',
      message:
          'A copy goes to your gallery, in an "$_album" album. Outside the '
          "vault it isn't encrypted, and other apps can see it.",
      icon: Icons.download_rounded,
      confirmLabel: 'Save',
      destructive: false,
      preview: ConfirmPreview(
        leading: PhotoStack(items: items),
        title: one
            ? (caption.isEmpty ? 'Photo' : caption)
            : _photos(items.length),
        subtitle: 'Gallery › $_album',
      ),
    );
    if (!confirmed) return;

    // The permission prompt (older Android only) can background the app.
    final allowed = await LockSuspension.during(
      () => Gal.requestAccess(toAlbum: true),
    );
    if (!allowed) {
      VaultIsland.show("Couldn't save: allow Obsidian to add photos");
      return;
    }

    if (!one) {
      VaultIsland.show(
        'Saving ${_photos(items.length)}…',
        tone: IslandTone.info,
      );
    }
    var saved = 0;
    for (final item in items) {
      try {
        await Gal.putImageBytes(
          await store.readFull(item.fileId),
          album: _album,
          name: 'obsidian_${item.createdAt.millisecondsSinceEpoch}',
        );
        saved++;
      } on Object {
        // Counted below; one bad file shouldn't stop the rest.
      }
    }

    final failed = items.length - saved;
    VaultIsland.show(switch ((saved, failed)) {
      (_, 0) when one => 'Saved to Gallery · $_album',
      (_, 0) => 'Saved ${_photos(saved)} to Gallery · $_album',
      (0, _) => "Couldn't save ${one ? 'the photo' : 'the photos'}",
      _ => "Saved ${_photos(saved)} · couldn't save $failed",
    });
  }

  /// [deleteMany] for one photo.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    MemoryItem item,
  ) => deleteMany(context, ref, [item]);

  static String _count(int n) => '$n ${n == 1 ? 'memory' : 'memories'}';
}
