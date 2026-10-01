import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../data/document_reader.dart';

/// Picking a file to import.
abstract final class ImportActions {
  /// Larger files are very unlikely to be worth sending to the AI.
  static const _maxBytes = 25 * 1024 * 1024;

  static Future<void> pick(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final List<PlatformFile> files;
    try {
      files = await LockSuspension.during(
        () => FilePicker.pickFiles(
          dialogTitle: 'Import a text file, PDF or image',
          type: FileType.custom,
          allowedExtensions: DocumentReader.allExtensions,
        ),
      );
    } on PlatformException {
      showVaultSnackBar(messenger, "Couldn't open the file picker");
      return;
    }
    if (files.isEmpty) return;

    final file = files.first;
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      showVaultSnackBar(messenger, 'That file is too big to import');
      return;
    }
    router.push(AppRoutes.importFile, extra: (name: file.name, bytes: bytes));
  }
}
