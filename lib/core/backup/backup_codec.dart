import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// The backup password didn't open the file.
class WrongBackupPassword implements Exception {
  const WrongBackupPassword();
}

/// The file isn't an Obsidian backup, or it's damaged.
class InvalidBackupFile implements Exception {
  const InvalidBackupFile(this.reason);

  final String reason;
}

/// Password-encrypted container for vault backups.
///
/// Layout (all integers big-endian):
///
///     magic "OBSIDNBK" (8) | version (1) | iterations (4) | salt (16)
///     | chunk count (4) | chunks…
///
/// Each chunk is `length (4) | nonce (12) | ciphertext | GCM tag (16)`,
/// sealed with AES-256-GCM. The key comes from the password via
/// PBKDF2-HMAC-SHA256. Every chunk authenticates the header plus its own
/// index, so chunks can't be swapped, dropped or re-ordered unnoticed.
///
/// Pure Dart with no Flutter imports, so it can run inside `Isolate.run`.
abstract final class BackupCodec {
  static const _magic = 'OBSIDNBK';
  static const _version = 1;
  static const _iterations = 310000;
  static const _saltLength = 16;
  static const _headerLength = 8 + 1 + 4 + _saltLength;

  static final _aes = AesGcm.with256bits();

  /// Seals [chunks] (chunk 0 is conventionally the manifest).
  static Future<Uint8List> encode(
    String password,
    List<Uint8List> chunks,
  ) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));

    final header = BytesBuilder()
      ..add(ascii.encode(_magic))
      ..addByte(_version)
      ..add(_u32(_iterations))
      ..add(salt);
    final headerBytes = header.toBytes();
    final key = await _deriveKey(password, salt, _iterations);

    final out = BytesBuilder(copy: false)
      ..add(headerBytes)
      ..add(_u32(chunks.length));
    for (final (i, chunk) in chunks.indexed) {
      final box = await _aes.encrypt(
        chunk,
        secretKey: key,
        aad: [...headerBytes, ..._u32(i)],
      );
      final sealed = box.concatenation();
      out
        ..add(_u32(sealed.length))
        ..add(sealed);
    }
    return out.toBytes();
  }

  /// Opens a backup made by [encode], returning its chunks in order.
  static Future<List<Uint8List>> decode(String password, Uint8List data) async {
    if (data.length < _headerLength + 4 ||
        ascii.decode(data.sublist(0, 8), allowInvalid: true) != _magic) {
      throw const InvalidBackupFile("This isn't an Obsidian backup.");
    }
    final view = ByteData.sublistView(data);
    final version = data[8];
    if (version != _version) {
      throw const InvalidBackupFile(
        'This backup was made by a newer version of Obsidian.',
      );
    }
    final iterations = view.getUint32(9);
    final salt = data.sublist(13, _headerLength);
    final headerBytes = data.sublist(0, _headerLength);
    final key = await _deriveKey(password, salt, iterations);

    final count = view.getUint32(_headerLength);
    var offset = _headerLength + 4;
    final chunks = <Uint8List>[];

    for (var i = 0; i < count; i++) {
      if (offset + 4 > data.length) throw _damaged;
      final length = view.getUint32(offset);
      offset += 4;
      if (offset + length > data.length) throw _damaged;

      final box = SecretBox.fromConcatenation(
        data.sublist(offset, offset + length),
        nonceLength: _aes.nonceLength,
        macLength: _aes.macAlgorithm.macLength,
      );
      offset += length;

      try {
        final plain = await _aes.decrypt(
          box,
          secretKey: key,
          aad: [...headerBytes, ..._u32(i)],
        );
        chunks.add(Uint8List.fromList(plain));
      } on SecretBoxAuthenticationError {
        // Failing on the first chunk means the password is wrong; later
        // failures mean the file was altered or truncated.
        throw i == 0 ? const WrongBackupPassword() : _damaged;
      }
    }
    return chunks;
  }

  static const _damaged = InvalidBackupFile(
    'This backup is damaged and can’t be restored.',
  );

  static Future<SecretKey> _deriveKey(
    String password,
    List<int> salt,
    int iterations,
  ) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: password, nonce: salt);
  }

  static Uint8List _u32(int value) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, value);
}
