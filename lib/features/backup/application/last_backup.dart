import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_store.dart';

final lastBackupProvider = AsyncNotifierProvider<LastBackup, DateTime?>(
  LastBackup.new,
);

/// When the vault was last backed up, or null if never.
class LastBackup extends AsyncNotifier<DateTime?> {
  @override
  Future<DateTime?> build() async {
    final raw = await ref
        .read(secureStoreProvider)
        .read(key: SecureKeys.lastBackupAt);
    final ms = int.tryParse(raw ?? '');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> markNow() async {
    final now = DateTime.now();
    await ref
        .read(secureStoreProvider)
        .write(
          key: SecureKeys.lastBackupAt,
          value: now.millisecondsSinceEpoch.toString(),
        );
    state = AsyncData(now);
  }
}
