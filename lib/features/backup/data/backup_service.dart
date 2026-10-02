import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/backup/backup_codec.dart';
import '../../../core/database/app_database.dart';
import '../../../core/storage/encrypted_media_store.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(appDatabaseProvider),
    ref.watch(mediaStoreProvider),
  ),
);

/// A decrypted backup, ready to inspect and restore.
class BackupContents {
  const BackupContents({
    required this.createdAt,
    required this.links,
    required this.passwords,
    required this.memories,
    required this.folders,
    required this.notes,
    required this.cards,
    required this.files,
    required this.photos,
    required this.cardPhotos,
    required this.fileBytes,
  });

  final DateTime createdAt;
  final List<Map<String, Object?>> links;
  final List<Map<String, Object?>> passwords;
  final List<Map<String, Object?>> memories;

  /// Memory folders; empty for backups made before folders existed.
  final List<Map<String, Object?>> folders;

  /// Secure notes; empty for backups made before notes existed.
  final List<Map<String, Object?>> notes;

  /// Wallet cards; empty for backups made before the wallet existed.
  final List<Map<String, Object?>> cards;

  /// Full-size photo bytes, in the same order as [memories].
  final List<Uint8List> photos;

  /// Files; empty for backups made before Files existed.
  final List<Map<String, Object?>> files;

  /// Card photos in [cardPhotoIds] order.
  final List<Uint8List> cardPhotos;

  /// File bytes, in the same order as [files].
  final List<Uint8List> fileBytes;
}

/// The file ids of every card photo in [cards], front before back, in
/// the order their bytes are stored in a backup.
List<String> cardPhotoIds(List<Map<String, Object?>> cards) => [
  for (final card in cards) ...[
    ?card['front_file_id'] as String?,
    ?card['back_file_id'] as String?,
  ],
];

/// Builds and restores whole-vault backups.
///
/// Rows travel as raw table rows, so the backup mirrors the schema; the
/// schema version is recorded to refuse backups from a newer app.
class BackupService {
  BackupService(this._db, this._media);

  final Database _db;
  final EncryptedMediaStore _media;

  static const _format = 1;
  static const _tables = [
    'links',
    'passwords',
    'memories',
    'memory_folders',
    'notes',
    'cards',
    'files',
  ];

  Future<Uint8List> create(String password) async {
    final links = await _db.query('links');
    final passwords = await _db.query('passwords');
    final memories = await _db.query('memories');
    final folders = await _db.query('memory_folders');
    final notes = await _db.query('notes');
    final cards = await _db.query('cards');
    final files = await _db.query('files');
    final photos = [
      for (final m in memories) await _media.readFull(m['file_id']! as String),
      for (final id in cardPhotoIds(cards)) await _media.readFull(id),
      for (final f in files) await _media.readFile(f['file_id']! as String),
    ];

    final manifest = utf8.encode(
      jsonEncode({
        'app': 'obsidian',
        'format': _format,
        'schemaVersion': AppDatabase.schemaVersion,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'links': links,
        'passwords': passwords,
        'memories': memories,
        'folders': folders,
        'notes': notes,
        'cards': cards,
        'files': files,
      }),
    );

    return Isolate.run(
      () => BackupCodec.encode(password, [manifest, ...photos]),
    );
  }

  /// Decrypts [file]. Throws [WrongBackupPassword] or [InvalidBackupFile].
  Future<BackupContents> open(Uint8List file, String password) async {
    final chunks = await Isolate.run(() => BackupCodec.decode(password, file));
    if (chunks.isEmpty) throw const InvalidBackupFile('This backup is empty.');

    final Map<String, Object?> manifest;
    try {
      manifest = jsonDecode(utf8.decode(chunks.first)) as Map<String, Object?>;
    } on FormatException {
      throw const InvalidBackupFile('This backup is damaged.');
    }
    if (manifest['app'] != 'obsidian') {
      throw const InvalidBackupFile("This isn't an Obsidian backup.");
    }
    final schema = manifest['schemaVersion'] as int? ?? 0;
    if (schema > AppDatabase.schemaVersion) {
      throw const InvalidBackupFile(
        'This backup was made by a newer version of Obsidian.',
      );
    }

    List<Map<String, Object?>> rows(String key) => [
      for (final row in (manifest[key] as List?) ?? const [])
        Map<String, Object?>.from(row as Map),
    ];

    final memories = rows('memories');
    final cards = rows('cards');
    final files = rows('files');
    final cardPhotoCount = cardPhotoIds(cards).length;
    if (chunks.length - 1 != memories.length + cardPhotoCount + files.length) {
      throw const InvalidBackupFile('This backup is missing photos or files.');
    }
    final firstCardPhoto = 1 + memories.length;
    final firstFile = firstCardPhoto + cardPhotoCount;

    return BackupContents(
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        manifest['createdAt'] as int? ?? 0,
      ),
      links: rows('links'),
      passwords: rows('passwords'),
      memories: memories,
      folders: rows('folders'),
      notes: rows('notes'),
      cards: cards,
      files: files,
      photos: chunks.sublist(1, firstCardPhoto),
      cardPhotos: chunks.sublist(firstCardPhoto, firstFile),
      fileBytes: chunks.sublist(firstFile),
    );
  }

  /// Replaces the whole vault with [contents].
  ///
  /// Photos are encrypted into new files first and the database swap
  /// happens in a single transaction, so a failure anywhere leaves the
  /// current vault exactly as it was.
  Future<void> restore(
    BackupContents contents, {
    void Function(int done, int total)? onProgress,
  }) async {
    final total =
        contents.photos.length +
        contents.cardPhotos.length +
        contents.fileBytes.length;
    final imported = <String>[];
    final memoryRows = <Map<String, Object?>>[];
    final cardRows = <Map<String, Object?>>[];
    final fileRows = <Map<String, Object?>>[];

    try {
      for (final (i, row) in contents.memories.indexed) {
        final stored = await _media.importImage(contents.photos[i]);
        imported.add(stored.fileId);
        memoryRows.add({
          ...row,
          'file_id': stored.fileId,
          'width': stored.width,
          'height': stored.height,
          'size_bytes': stored.sizeBytes,
        });
        onProgress?.call(i + 1, total);
      }

      // Card photos get new file ids too; each card points at its own.
      final newIds = <String, String>{};
      for (final (i, oldId) in cardPhotoIds(contents.cards).indexed) {
        final stored = await _media.importImage(contents.cardPhotos[i]);
        imported.add(stored.fileId);
        newIds[oldId] = stored.fileId;
        onProgress?.call(contents.photos.length + i + 1, total);
      }
      for (final row in contents.cards) {
        cardRows.add({
          ...row,
          'front_file_id': newIds[row['front_file_id']],
          'back_file_id': newIds[row['back_file_id']],
        });
      }

      final done = contents.photos.length + contents.cardPhotos.length;
      for (final (i, row) in contents.files.indexed) {
        final fileId = await _media.importFile(contents.fileBytes[i]);
        imported.add(fileId);
        fileRows.add({...row, 'file_id': fileId});
        onProgress?.call(done + i + 1, total);
      }

      await _db.transaction((txn) async {
        for (final table in _tables) {
          await txn.delete(table);
        }
        final batch = txn.batch();
        // Folders first so restored photos can point at them.
        for (final row in contents.folders) {
          batch.insert('memory_folders', row);
        }
        for (final row in contents.links) {
          batch.insert('links', row);
        }
        for (final row in contents.passwords) {
          batch.insert('passwords', row);
        }
        for (final row in contents.notes) {
          batch.insert('notes', row);
        }
        for (final row in cardRows) {
          batch.insert('cards', row);
        }
        for (final row in fileRows) {
          batch.insert('files', row);
        }
        for (final row in memoryRows) {
          batch.insert('memories', row);
        }
        await batch.commit(noResult: true);
      });
    } on Object {
      for (final id in imported) {
        await _media.delete(id);
      }
      rethrow;
    }

    // The old vault's photos, card photos and files are no longer
    // referenced.
    await _media.deleteOrphans(imported.toSet());
  }
}
