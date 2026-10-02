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
    required this.capsules,
    required this.photos,
  });

  final DateTime createdAt;
  final List<Map<String, Object?>> links;
  final List<Map<String, Object?>> passwords;
  final List<Map<String, Object?>> memories;

  /// Memory folders; empty for backups made before folders existed.
  final List<Map<String, Object?>> folders;

  /// Secure notes; empty for backups made before notes existed.
  final List<Map<String, Object?>> notes;

  /// Time capsules; empty for backups made before capsules existed.
  final List<Map<String, Object?>> capsules;

  /// Full-size photo bytes, in the same order as [memories].
  final List<Uint8List> photos;
}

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
    'capsules',
  ];

  Future<Uint8List> create(String password) async {
    final links = await _db.query('links');
    final passwords = await _db.query('passwords');
    final memories = await _db.query('memories');
    final folders = await _db.query('memory_folders');
    final notes = await _db.query('notes');
    final capsules = await _db.query('capsules');
    final photos = [
      for (final m in memories) await _media.readFull(m['file_id']! as String),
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
        'capsules': capsules,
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
    if (chunks.length - 1 != memories.length) {
      throw const InvalidBackupFile('This backup is missing photos.');
    }

    return BackupContents(
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        manifest['createdAt'] as int? ?? 0,
      ),
      links: rows('links'),
      passwords: rows('passwords'),
      memories: memories,
      folders: rows('folders'),
      notes: rows('notes'),
      capsules: rows('capsules'),
      photos: chunks.sublist(1),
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
    final total = contents.photos.length;
    final imported = <String>[];
    final memoryRows = <Map<String, Object?>>[];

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

      await _db.transaction((txn) async {
        for (final table in _tables) {
          await txn.delete(table);
        }
        final batch = txn.batch();
        // Folders first so restored photos can point at them.
        for (final row in contents.folders) {
          batch.insert('memory_folders', row);
        }
        for (final row in contents.capsules) {
          batch.insert('capsules', row);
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

    // The old vault's photo files are no longer referenced.
    await _media.deleteOrphans(imported.toSet());
  }
}
