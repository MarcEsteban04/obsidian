import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/encrypted_media_store.dart';

/// Decrypted thumbnail bytes, cached for the session so grids scroll
/// smoothly. Keyed by file id.
final memoryThumbnailProvider = FutureProvider.family<Uint8List, String>(
  (ref, fileId) => ref.read(mediaStoreProvider).readThumbnail(fileId),
);

/// Decrypted full-size bytes, released as soon as the viewer stops
/// showing the photo.
final memoryFullImageProvider = FutureProvider.autoDispose
    .family<Uint8List, String>(
      (ref, fileId) => ref.read(mediaStoreProvider).readFull(fileId),
    );
