import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/platform/window_security.dart';
import 'core/security/secure_store.dart';
import 'core/storage/encrypted_media_store.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemOverlay);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  const secureStore = FlutterSecureStorage();
  final authRepository = AuthRepository(secureStore);
  final (database, mediaStore, _) = await (
    AppDatabase.open(secureStore),
    EncryptedMediaStore.open(secureStore),
    authRepository.load(),
  ).wait;
  await WindowSecurity.setSecure(authRepository.hideInRecents);

  runApp(
    ProviderScope(
      overrides: [
        secureStoreProvider.overrideWithValue(secureStore),
        authRepositoryProvider.overrideWithValue(authRepository),
        appDatabaseProvider.overrideWithValue(database),
        mediaStoreProvider.overrideWithValue(mediaStore),
      ],
      child: const ObsidianApp(),
    ),
  );
}
