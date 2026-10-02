import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../security/secure_store.dart';

/// Opened once in `main.dart` and injected via an override.
final appDatabaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('AppDatabase must be opened in main()'),
);

/// The vault's encrypted SQLite database (SQLCipher).
///
/// The whole file is AES-256 encrypted with a random key generated on first
/// launch and held in the platform keystore, never derived from the PIN.
abstract final class AppDatabase {
  static const _fileName = 'obsidian.db';

  /// Schema steps, applied in order; the schema version is the list length.
  /// Never edit a step that has run on a device — append a new one.
  static final _migrations = <Future<void> Function(Batch batch)>[
    // v1: links.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE links (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            url         TEXT    NOT NULL,
            title       TEXT    NOT NULL,
            note        TEXT    NOT NULL DEFAULT '',
            is_favorite INTEGER NOT NULL DEFAULT 0,
            created_at  INTEGER NOT NULL,
            updated_at  INTEGER NOT NULL
          )
        ''')
        ..execute('CREATE INDEX idx_links_created_at ON links (created_at)');
    },
    // v2: passwords.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE passwords (
            id                  INTEGER PRIMARY KEY AUTOINCREMENT,
            title               TEXT    NOT NULL,
            username            TEXT    NOT NULL DEFAULT '',
            password            TEXT    NOT NULL,
            website             TEXT    NOT NULL DEFAULT '',
            note                TEXT    NOT NULL DEFAULT '',
            is_favorite         INTEGER NOT NULL DEFAULT 0,
            created_at          INTEGER NOT NULL,
            updated_at          INTEGER NOT NULL,
            password_changed_at INTEGER NOT NULL
          )
        ''')
        ..execute('CREATE INDEX idx_passwords_title ON passwords (title)');
    },
    // v3: memories (image bytes live encrypted on disk, keyed by file_id).
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE memories (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            file_id     TEXT    NOT NULL UNIQUE,
            caption     TEXT    NOT NULL DEFAULT '',
            is_favorite INTEGER NOT NULL DEFAULT 0,
            width       INTEGER NOT NULL,
            height      INTEGER NOT NULL,
            size_bytes  INTEGER NOT NULL,
            created_at  INTEGER NOT NULL,
            updated_at  INTEGER NOT NULL
          )
        ''')
        ..execute(
          'CREATE INDEX idx_memories_created_at ON memories (created_at)',
        );
    },
    // v4: memory folders. A photo lives in at most one folder; NULL means
    // it's unsorted. Folder deletes clear folder_id in app code.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE memory_folders (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            name       TEXT    NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''')
        ..execute('ALTER TABLE memories ADD COLUMN folder_id INTEGER')
        ..execute('CREATE INDEX idx_memories_folder ON memories (folder_id)');
    },
    // v5: secure notes. Sensitive notes stay masked until revealed.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE notes (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            title        TEXT    NOT NULL,
            body         TEXT    NOT NULL DEFAULT '',
            is_sensitive INTEGER NOT NULL DEFAULT 0,
            is_favorite  INTEGER NOT NULL DEFAULT 0,
            created_at   INTEGER NOT NULL,
            updated_at   INTEGER NOT NULL
          )
        ''')
        ..execute('CREATE INDEX idx_notes_updated_at ON notes (updated_at)');
    },
    // v6: Recently deleted (a deleted_at stamp instead of removing rows)
    // and time capsules (removed again in v7).
    (batch) async {
      for (final table in ['links', 'passwords', 'notes', 'memories']) {
        batch.execute('ALTER TABLE $table ADD COLUMN deleted_at INTEGER');
      }
      batch
        ..execute('ALTER TABLE memories ADD COLUMN capsule_id INTEGER')
        ..execute('CREATE INDEX idx_memories_capsule ON memories (capsule_id)')
        ..execute('''
          CREATE TABLE capsules (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            title      TEXT    NOT NULL,
            message    TEXT    NOT NULL DEFAULT '',
            unlock_at  INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            opened_at  INTEGER,
            deleted_at INTEGER
          )
        ''');
    },
    // v7: the wallet (IDs and cards, with encrypted front and back photos)
    // replaces time capsules. Photos still sealed in a capsule are released
    // into Photos; the unused memories.capsule_id column stays, empty.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE cards (
            id            INTEGER PRIMARY KEY AUTOINCREMENT,
            kind          TEXT    NOT NULL,
            title         TEXT    NOT NULL,
            holder        TEXT    NOT NULL DEFAULT '',
            number        TEXT    NOT NULL DEFAULT '',
            expires_on    INTEGER,
            details       TEXT    NOT NULL DEFAULT '',
            front_file_id TEXT,
            back_file_id  TEXT,
            is_favorite   INTEGER NOT NULL DEFAULT 0,
            created_at    INTEGER NOT NULL,
            updated_at    INTEGER NOT NULL,
            deleted_at    INTEGER
          )
        ''')
        ..execute('UPDATE memories SET capsule_id = NULL')
        ..execute('DROP INDEX IF EXISTS idx_memories_capsule')
        ..execute('DROP TABLE IF EXISTS capsules');
    },
    // v8: files (PDFs, spreadsheets, documents…), encrypted on disk under
    // file_id like photos.
    (batch) async {
      batch
        ..execute('''
          CREATE TABLE files (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            file_id     TEXT    NOT NULL UNIQUE,
            name        TEXT    NOT NULL,
            size_bytes  INTEGER NOT NULL,
            note        TEXT    NOT NULL DEFAULT '',
            is_favorite INTEGER NOT NULL DEFAULT 0,
            created_at  INTEGER NOT NULL,
            updated_at  INTEGER NOT NULL,
            deleted_at  INTEGER
          )
        ''')
        ..execute('CREATE INDEX idx_files_created_at ON files (created_at)');
    },
  ];

  /// Current schema version, recorded in backups.
  static int get schemaVersion => _migrations.length;

  static Future<Database> open(FlutterSecureStorage secureStore) async {
    final password = await _loadOrCreateKey(secureStore);
    final path = p.join(await getDatabasesPath(), _fileName);

    return openDatabase(
      path,
      password: password,
      version: schemaVersion,
      onCreate: (db, version) => _migrate(db, 0, version),
      onUpgrade: _migrate,
    );
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    final batch = db.batch();
    for (var version = from; version < to; version++) {
      await _migrations[version](batch);
    }
    await batch.commit(noResult: true);
  }

  static Future<String> _loadOrCreateKey(
    FlutterSecureStorage secureStore,
  ) async {
    final stored = await secureStore.read(key: SecureKeys.databaseKey);
    if (stored != null) return stored;

    final random = Random.secure();
    final key = base64Encode(List.generate(32, (_) => random.nextInt(256)));
    await secureStore.write(key: SecureKeys.databaseKey, value: key);
    return key;
  }
}
