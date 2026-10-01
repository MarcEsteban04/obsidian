import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/core/backup/backup_codec.dart';

void main() {
  const password = 'correct horse battery staple';
  final manifest = Uint8List.fromList(utf8.encode('{"links":[1,2,3]}'));
  final photo = Uint8List.fromList(List.generate(5000, (i) => i % 256));
  final empty = Uint8List(0);

  late Uint8List backup;

  setUpAll(() async {
    backup = await BackupCodec.encode(password, [manifest, photo, empty]);
  });

  test('round-trips every chunk exactly', () async {
    final chunks = await BackupCodec.decode(password, backup);
    expect(chunks, hasLength(3));
    expect(chunks[0], manifest);
    expect(chunks[1], photo);
    expect(chunks[2], isEmpty);
  });

  test('ciphertext does not contain the plaintext', () {
    final text = latin1.decode(backup, allowInvalid: true);
    expect(text.contains('"links"'), isFalse);
  });

  test('rejects a wrong password', () {
    expect(
      BackupCodec.decode('wrong password', backup),
      throwsA(isA<WrongBackupPassword>()),
    );
  });

  test('detects a tampered photo chunk', () {
    final tampered = Uint8List.fromList(backup);
    tampered[tampered.length - 100] ^= 0xFF;
    expect(
      BackupCodec.decode(password, tampered),
      throwsA(isA<InvalidBackupFile>()),
    );
  });

  test('detects tampering with the header', () {
    final tampered = Uint8List.fromList(backup);
    tampered[20] ^= 0x01; // inside the salt
    expect(
      BackupCodec.decode(password, tampered),
      throwsA(isA<WrongBackupPassword>()),
    );
  });

  test('detects truncation', () {
    final truncated = Uint8List.sublistView(backup, 0, backup.length - 10);
    expect(
      BackupCodec.decode(password, truncated),
      throwsA(isA<InvalidBackupFile>()),
    );
  });

  test('rejects files that are not backups', () {
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(64, 0)]);
    expect(
      BackupCodec.decode(password, jpeg),
      throwsA(isA<InvalidBackupFile>()),
    );
  });

  test(
    'two backups of the same data differ (random salt and nonces)',
    () async {
      final again = await BackupCodec.encode(password, [
        manifest,
        photo,
        empty,
      ]);
      expect(again, isNot(equals(backup)));
    },
  );
}
