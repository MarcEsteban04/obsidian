import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../security/secure_store.dart';

/// Opened once in `main.dart` and injected via an override.
final mediaStoreProvider = Provider<EncryptedMediaStore>(
  (ref) => throw UnimplementedError('EncryptedMediaStore must be opened'),
);

/// What [EncryptedMediaStore.importImage] stored.
class StoredImage {
  const StoredImage({
    required this.fileId,
    required this.width,
    required this.height,
    required this.sizeBytes,
  });

  final String fileId;

  /// Display dimensions (EXIF orientation applied), from the thumbnail.
  final int width;
  final int height;
  final int sizeBytes;
}

/// Photos and files on disk, each AES-256-GCM encrypted with a key held in
/// the platform keystore. Every image has a full-size file and a small JPEG
/// thumbnail for fast grids; other files are stored as they are. Plaintext
/// only ever exists in memory.
class EncryptedMediaStore {
  EncryptedMediaStore._(this._dir, this._key);

  final Directory _dir;
  final List<int> _key;

  static const _thumbMaxSide = 480;
  static const _fullSuffix = '.img';
  static const _thumbSuffix = '.thumb';
  static const _fileSuffix = '.file';

  static Future<EncryptedMediaStore> open(
    FlutterSecureStorage secureStore,
  ) async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'vault_media'));
    await dir.create(recursive: true);
    return EncryptedMediaStore._(dir, await _loadOrCreateKey(secureStore));
  }

  static Future<List<int>> _loadOrCreateKey(
    FlutterSecureStorage secureStore,
  ) async {
    final stored = await secureStore.read(key: SecureKeys.mediaKey);
    if (stored != null) return base64Decode(stored);

    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    await secureStore.write(key: SecureKeys.mediaKey, value: base64Encode(key));
    return key;
  }

  File _file(String id, String suffix) => File(p.join(_dir.path, '$id$suffix'));

  /// Encrypts [bytes] (a JPEG/PNG/WebP/HEIC the platform can decode) and
  /// writes it plus a thumbnail.
  Future<StoredImage> importImage(Uint8List bytes) async {
    // Decoding needs the engine, so it runs here; everything after this
    // (JPEG encoding, encryption, disk writes) runs off the UI isolate.
    final thumb = await _decodeThumbnail(bytes);
    final rgba = await thumb.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = thumb.width;
    final height = thumb.height;
    thumb.dispose();

    final id = _newId();
    final key = _key;
    final fullPath = _file(id, _fullSuffix).path;
    final thumbPath = _file(id, _thumbSuffix).path;
    final pixels = rgba!.buffer.asUint8List();

    await Isolate.run(() async {
      final thumbJpeg = img.encodeJpg(
        img.Image.fromBytes(
          width: width,
          height: height,
          bytes: pixels.buffer,
          numChannels: 4,
        ),
        quality: 82,
      );
      await File(thumbPath).writeAsBytes(await _encrypt(thumbJpeg, key));
      await File(fullPath).writeAsBytes(await _encrypt(bytes, key));
    });

    return StoredImage(
      fileId: id,
      width: width,
      height: height,
      sizeBytes: bytes.length,
    );
  }

  /// Encrypts any file (a PDF, a spreadsheet…) as it is. Returns its id.
  Future<String> importFile(Uint8List bytes) async {
    final id = _newId();
    final key = _key;
    final path = _file(id, _fileSuffix).path;
    await Isolate.run(
      () async => File(path).writeAsBytes(await _encrypt(bytes, key)),
    );
    return id;
  }

  Future<Uint8List> readFile(String id) => _read(_file(id, _fileSuffix).path);

  Future<bool> fileExists(String id) => _file(id, _fileSuffix).exists();

  Future<Uint8List> readThumbnail(String id) =>
      _read(_file(id, _thumbSuffix).path);

  Future<Uint8List> readFull(String id) => _read(_file(id, _fullSuffix).path);

  Future<Uint8List> _read(String path) {
    final key = _key;
    return Isolate.run(
      () async => _decrypt(await File(path).readAsBytes(), key),
    );
  }

  /// Whether both the photo and its thumbnail are still on disk.
  Future<bool> exists(String id) async =>
      await _file(id, _fullSuffix).exists() &&
      await _file(id, _thumbSuffix).exists();

  Future<void> delete(String id) async {
    for (final suffix in [_fullSuffix, _thumbSuffix, _fileSuffix]) {
      final file = _file(id, suffix);
      if (await file.exists()) await file.delete();
    }
  }

  /// Removes files no database row points to (e.g. left by a crash).
  Future<void> deleteOrphans(Set<String> keep) async {
    await for (final entity in _dir.list()) {
      if (entity is! File) continue;
      final id = p.basenameWithoutExtension(entity.path);
      if (!keep.contains(id)) await entity.delete();
    }
  }

  Future<ui.Image> _decodeThumbnail(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final landscape = descriptor.width >= descriptor.height;
    final codec = await descriptor.instantiateCodec(
      targetWidth: landscape ? _thumbMaxSide : null,
      targetHeight: landscape ? null : _thumbMaxSide,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return frame.image;
  }

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  // Stored as nonce (12) + ciphertext + MAC (16).
  static final _aes = AesGcm.with256bits();

  static Future<Uint8List> _encrypt(List<int> plain, List<int> key) async {
    final box = await _aes.encrypt(plain, secretKey: SecretKey(key));
    return box.concatenation();
  }

  static Future<Uint8List> _decrypt(List<int> data, List<int> key) async {
    final box = SecretBox.fromConcatenation(
      data,
      nonceLength: _aes.nonceLength,
      macLength: _aes.macAlgorithm.macLength,
    );
    return Uint8List.fromList(
      await _aes.decrypt(box, secretKey: SecretKey(key)),
    );
  }
}
