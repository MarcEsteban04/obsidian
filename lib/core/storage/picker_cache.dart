import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The image and file pickers copy every chosen photo or file into the app
/// cache as a plain file (the image picker often more than once). Those are
/// wiped here so nothing readable outlives the import.
abstract final class PickerCache {
  static final _pickerFolder = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  /// Where the file picker keeps its copies.
  static const _filePickerFolder = 'file_picker';

  static const _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
    '.gif',
  };

  static Future<void> purge() async {
    try {
      final cache = await getTemporaryDirectory();
      await for (final entity in cache.list()) {
        final name = p.basename(entity.path);
        if (entity is Directory &&
            (_pickerFolder.hasMatch(name) || name == _filePickerFolder)) {
          await entity.delete(recursive: true);
        } else if (entity is File &&
            _imageExtensions.contains(p.extension(name).toLowerCase())) {
          await entity.delete();
        }
      }
    } on FileSystemException {
      // Best effort; the next purge will try again.
    }
  }
}
