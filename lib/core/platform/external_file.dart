import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Hands a decrypted file to another app (Sheets, Docs, a PDF reader…).
///
/// The other app needs a real file, so a plain copy is written to a
/// private cache folder and shared through a content URI. Those copies are
/// wiped by [purge] whenever the vault locks or opens.
abstract final class ExternalFile {
  static const _channel = MethodChannel('obsidian/files');
  static const _folder = 'open';

  /// Returns false when no installed app can open it.
  static Future<bool> open({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final cache = await getTemporaryDirectory();
    // A folder per open, so two files with the same name can't collide.
    final dir = Directory(p.join(cache.path, _folder, _token()));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, _safeName(name)));
    await file.writeAsBytes(bytes, flush: true);
    final opened = await _channel.invokeMethod<bool>('open', {
      'path': file.path,
      'mimeType': mimeType,
    });
    return opened ?? false;
  }

  /// Deletes every plain copy handed out.
  static Future<void> purge() async {
    try {
      final dir = Directory(
        p.join((await getTemporaryDirectory()).path, _folder),
      );
      if (await dir.exists()) await dir.delete(recursive: true);
    } on FileSystemException {
      // Best effort; the next purge will try again.
    }
  }

  static String _safeName(String name) {
    final clean = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return clean.isEmpty ? 'file' : clean;
  }

  static String _token() {
    final random = Random.secure();
    return List.generate(
      8,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
