import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The image picker copies every chosen photo into the app cache as a
/// plain file (often more than one copy). Those are wiped here so nothing
/// readable outlives the import.
abstract final class PickerCache {
  static final _pickerFolder = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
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
        if (entity is Directory && _pickerFolder.hasMatch(name)) {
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
