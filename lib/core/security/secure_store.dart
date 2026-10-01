import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keys for values kept in the platform keystore.
abstract final class SecureKeys {
  static const databaseKey = 'obsidian.database_key';
  static const mediaKey = 'obsidian.media_key';
  static const pinHash = 'obsidian.pin_hash';
  static const faceUnlockEnabled = 'obsidian.face_unlock_enabled';
  static const faceTemplate = 'obsidian.face_template';
  static const failedAttempts = 'obsidian.failed_attempts';
  static const lockoutUntil = 'obsidian.lockout_until';
  static const autoLockSeconds = 'obsidian.auto_lock_seconds';
  static const hideInRecents = 'obsidian.hide_in_recents';
  static const lastBackupAt = 'obsidian.last_backup_at';
}

/// Keystore/Keychain-backed storage for secrets.
final secureStoreProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);
