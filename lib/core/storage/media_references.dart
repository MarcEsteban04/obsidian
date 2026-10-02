import 'package:sqflite_sqlcipher/sqflite.dart';

/// Which encrypted media files the database still points at.
abstract final class MediaReferences {
  /// Every file id in use: photos and files (live or in Recently deleted)
  /// and the front and back of wallet cards. Anything else in the media store is
  /// an orphan and safe to delete.
  static Future<Set<String>> inUse(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
      SELECT file_id AS id FROM memories
      UNION SELECT file_id FROM files
      UNION SELECT front_file_id FROM cards WHERE front_file_id IS NOT NULL
      UNION SELECT back_file_id FROM cards WHERE back_file_id IS NOT NULL
    ''');
    return {for (final r in rows) r['id']! as String};
  }
}
