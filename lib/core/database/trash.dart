import 'package:sqflite_sqlcipher/sqflite.dart';

/// Recently deleted: rows get a `deleted_at` stamp instead of being removed,
/// and are erased for good once they've sat there for [keepFor].
abstract final class Trash {
  static const column = 'deleted_at';

  /// WHERE clause for rows that haven't been deleted.
  static const live = 'deleted_at IS NULL';

  /// WHERE clause for rows in Recently deleted.
  static const deleted = 'deleted_at IS NOT NULL';

  static const keepFor = Duration(days: 30);

  /// Stamps (or with [at] null, clears) `deleted_at` on [ids] in [table].
  static Future<void> mark(
    DatabaseExecutor db,
    String table,
    List<int> ids, {
    required DateTime? at,
  }) async {
    if (ids.isEmpty) return;
    await db.update(
      table,
      {column: at?.millisecondsSinceEpoch},
      where: 'id IN (${List.filled(ids.length, '?').join(', ')})',
      whereArgs: ids,
    );
  }

  static DateTime? deletedAt(Map<String, Object?> row) {
    final ms = row[column] as int?;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// When something deleted at [deletedAt] will be erased for good.
  static DateTime erasesAt(DateTime deletedAt) => deletedAt.add(keepFor);
}
