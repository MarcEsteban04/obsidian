import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/security/secure_store.dart';
import '../domain/face_template.dart';

final faceTemplateStoreProvider = Provider<FaceTemplateStore>(
  (ref) => FaceTemplateStore(ref.watch(secureStoreProvider)),
);

/// Keeps the enrolled face template in the Android Keystore-backed store.
/// It is a list of numbers, not a photo: no image of your face is saved.
class FaceTemplateStore {
  FaceTemplateStore(this._store);

  final FlutterSecureStorage _store;

  Future<FaceTemplate?> load() async {
    final raw = await _store.read(key: SecureKeys.faceTemplate);
    if (raw == null) return null;
    try {
      return FaceTemplate.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  Future<void> save(FaceTemplate template) => _store.write(
    key: SecureKeys.faceTemplate,
    value: jsonEncode(template.toJson()),
  );

  Future<void> clear() => _store.delete(key: SecureKeys.faceTemplate);
}
