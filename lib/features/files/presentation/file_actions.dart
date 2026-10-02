import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/platform/external_file.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/storage/picker_cache.dart';
import '../../../core/utils/file_size.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/vault_island.dart';
import '../../import/data/document_reader.dart';
import '../application/files_controller.dart';
import '../domain/vault_file.dart';
import 'widgets/file_badge.dart';
import 'widgets/file_details_sheet.dart';

/// User actions on files, shared by the list, the viewer and quick add.
abstract final class FileActions {
  /// Picks any files and encrypts them into the vault.
  static Future<void> add(
    BuildContext context,
    WidgetRef ref, {
    bool goToList = false,
  }) async {
    final router = GoRouter.of(context);
    final List<PlatformFile> picked;
    try {
      picked = await LockSuspension.during(
        () => FilePicker.pickFiles(dialogTitle: 'Add files to the vault'),
      );
    } on PlatformException {
      VaultIsland.show("Couldn't open the file picker");
      return;
    }
    if (picked.isEmpty) return;

    if (goToList) router.go(AppRoutes.files);
    final files = [
      for (final file in picked)
        (name: file.name, bytes: await file.readAsBytes()),
    ];
    // The picker's plain copies; the bytes are in memory now.
    await PickerCache.purge();
    final result = await ref.read(filesControllerProvider.notifier).add(files);

    String count(int n) => '$n ${n == 1 ? 'file' : 'files'}';
    final problems = [
      if (result.tooBig > 0)
        '${result.tooBig} over '
            '${FileSize.format(FilesController.maxBytes)}',
      if (result.failed > 0) '${result.failed} failed',
    ];
    VaultIsland.show(
      result.added == 0
          ? problems.isEmpty
                ? 'Nothing added'
                : "Couldn't add: ${problems.join(', ')}"
          : [
              '${count(result.added)} encrypted into the vault',
              ...problems,
            ].join(' · '),
      tone: result.added == 0 ? IslandTone.error : IslandTone.success,
    );
  }

  /// Hands a decrypted copy to another app. The copy is wiped when the
  /// vault locks.
  static Future<void> openElsewhere(WidgetRef ref, VaultFile file) async {
    try {
      final bytes = await ref
          .read(filesControllerProvider.notifier)
          .bytesOf(file);
      final opened = await ExternalFile.open(
        name: file.name,
        bytes: bytes,
        mimeType: file.mimeType,
      );
      if (!opened) {
        VaultIsland.show('No app on this phone can open .${file.extension}');
      }
    } on Object {
      VaultIsland.show("Couldn't open this file", tone: IslandTone.error);
    }
  }

  /// Saves a plain copy wherever the user picks (Downloads, Drive…).
  static Future<void> saveCopy(WidgetRef ref, VaultFile file) async {
    try {
      final bytes = await ref
          .read(filesControllerProvider.notifier)
          .bytesOf(file);
      final saved = await LockSuspension.during(
        () => FilePicker.saveFile(
          fileName: file.name,
          bytes: bytes,
          mimeType: file.mimeType,
          dialogTitle: 'Save a copy',
        ),
      );
      if (saved != null) {
        HapticFeedback.mediumImpact();
        VaultIsland.show('Copy saved · it isn’t encrypted there');
      }
    } on Object {
      VaultIsland.show("Couldn't save a copy", tone: IslandTone.error);
    }
  }

  /// Whether Obsidia can pull logins, links and notes out of [file].
  static bool canExtract(VaultFile file) =>
      DocumentReader.allExtensions.contains(file.extension);

  /// Opens the import review with this file, so Obsidia can pull out the
  /// logins, links and notes inside.
  static Future<void> extract(
    BuildContext context,
    WidgetRef ref,
    VaultFile file,
  ) async {
    final router = GoRouter.of(context);
    try {
      final bytes = await ref
          .read(filesControllerProvider.notifier)
          .bytesOf(file);
      router.push(AppRoutes.importFile, extra: (name: file.name, bytes: bytes));
    } on Object {
      VaultIsland.show("Couldn't read this file", tone: IslandTone.error);
    }
  }

  static Future<void> editDetails(
    BuildContext context,
    WidgetRef ref,
    VaultFile file,
  ) async {
    final details = await FileDetailsSheet.show(context, file);
    if (details == null) return;
    await ref
        .read(filesControllerProvider.notifier)
        .edit(file, name: details.name, note: details.note);
    VaultIsland.show('Details saved');
  }

  static Future<bool> confirmDelete(BuildContext context, VaultFile file) {
    return ConfirmSheet.show(
      context,
      title: 'Delete this file?',
      message: 'It disappears from Files.',
      undoable: true,
      preview: ConfirmPreview(
        leading: FileBadge(name: file.name, size: 44),
        title: file.baseName,
        subtitle: '${file.format.label} · ${FileSize.format(file.sizeBytes)}',
      ),
    );
  }

  /// Asks first (unless [confirmed], e.g. after a swipe already asked),
  /// then deletes with a short undo. Returns whether it was deleted.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    VaultFile file, {
    bool confirmed = false,
  }) async {
    final controller = ref.read(filesControllerProvider.notifier);
    if (!confirmed && !await confirmDelete(context, file)) return false;
    controller.delete(file);
    VaultIsland.show(
      'File deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(file),
    );
    return true;
  }
}
