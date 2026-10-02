import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/assistant/presentation/assistant_screen.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/application/auth_state.dart';
import '../features/auth/presentation/change_pin_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/pin_setup_screen.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/backup/presentation/restore_screen.dart';
import '../features/files/presentation/file_view_screen.dart';
import '../features/files/presentation/files_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/import/presentation/import_screen.dart';
import '../features/links/presentation/link_editor_screen.dart';
import '../features/links/presentation/links_screen.dart';
import '../features/memories/presentation/memories_screen.dart';
import '../features/memories/presentation/memory_folder_screen.dart';
import '../features/memories/presentation/memory_viewer_screen.dart';
import '../features/notes/presentation/note_editor_screen.dart';
import '../features/notes/presentation/note_view_screen.dart';
import '../features/notes/presentation/notes_screen.dart';
import '../features/passwords/presentation/password_editor_screen.dart';
import '../features/passwords/presentation/passwords_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/trash/presentation/trash_screen.dart';
import '../features/wallet/presentation/card_editor_screen.dart';
import '../features/wallet/presentation/card_show_screen.dart';
import '../features/wallet/presentation/card_view_screen.dart';
import '../features/wallet/presentation/wallet_screen.dart';
import '../features/welcome/presentation/welcome_screen.dart';
import 'routes.dart';

/// Auth state drives navigation: onboarding until a PIN exists, the login
/// screen while locked, and the vault once unlocked.
final routerProvider = Provider<GoRouter>((ref) {
  final authStatus = ValueNotifier(ref.read(authControllerProvider).status);
  ref
    ..listen(
      authControllerProvider.select((s) => s.status),
      (_, status) => authStatus.value = status,
    )
    ..onDispose(authStatus.dispose);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: authStatus,
    redirect: (context, state) {
      final location = state.matchedLocation;
      return switch (authStatus.value) {
        AuthStatus.needsSetup =>
          AppRoutes.onboarding.contains(location) ? null : AppRoutes.welcome,
        AuthStatus.locked =>
          location == AppRoutes.login ? null : AppRoutes.login,
        AuthStatus.unlocked =>
          location == AppRoutes.login || AppRoutes.onboarding.contains(location)
              ? AppRoutes.home
              : null,
      };
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        pageBuilder: (_, state) => _fade(state, const WelcomeScreen()),
      ),
      GoRoute(path: AppRoutes.setup, builder: (_, _) => const PinSetupScreen()),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (_, state) => _fade(state, const LoginScreen()),
      ),
      // Unlocked app: each tab keeps its own navigation stack and state.
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, state, shell) =>
            _fade(state, AppShell(navigationShell: shell)),
        branches: [
          _tab(
            AppRoutes.home,
            const HomeScreen(),
            routes: [
              GoRoute(
                path: AppRoutes.notesPattern,
                pageBuilder: (_, state) => _slideUp(state, const NotesScreen()),
              ),
              GoRoute(
                path: AppRoutes.filesPattern,
                pageBuilder: (_, state) => _slideUp(state, const FilesScreen()),
              ),
              GoRoute(
                path: AppRoutes.walletPattern,
                pageBuilder: (_, state) =>
                    _slideUp(state, const WalletScreen()),
              ),
            ],
          ),
          _tab(AppRoutes.links, const LinksScreen()),
          _tab(
            AppRoutes.memories,
            const MemoriesScreen(),
            routes: [
              GoRoute(
                path: AppRoutes.memoryFolderPattern,
                pageBuilder: (_, state) => _slideUp(
                  state,
                  MemoryFolderScreen(
                    folderId: int.parse(state.pathParameters['id']!),
                  ),
                ),
              ),
            ],
          ),
          _tab(AppRoutes.passwords, const PasswordsScreen()),
        ],
      ),
      // Editors slide up over the shell, hiding the nav bar.
      GoRoute(
        path: AppRoutes.linkNew,
        pageBuilder: (_, state) => _slideUp(state, const LinkEditorScreen()),
      ),
      GoRoute(
        path: AppRoutes.linkEditPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          LinkEditorScreen(linkId: int.tryParse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.noteNew,
        pageBuilder: (_, state) => _slideUp(state, const NoteEditorScreen()),
      ),
      GoRoute(
        path: AppRoutes.cardNew,
        pageBuilder: (_, state) => _slideUp(state, const CardEditorScreen()),
      ),
      GoRoute(
        path: AppRoutes.cardEditPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          CardEditorScreen(cardId: int.tryParse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.cardShowPattern,
        pageBuilder: (_, state) => _fade(
          state,
          CardShowScreen(
            cardId: int.parse(state.pathParameters['id']!),
            back: state.uri.queryParameters['side'] == 'back',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.cardViewPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          CardViewScreen(cardId: int.parse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.fileViewPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          FileViewScreen(fileId: int.parse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.trash,
        pageBuilder: (_, state) => _slideUp(state, const TrashScreen()),
      ),
      GoRoute(
        path: AppRoutes.noteEditPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          NoteEditorScreen(noteId: int.tryParse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.noteViewPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          NoteViewScreen(noteId: int.parse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: AppRoutes.importFile,
        // The file only exists in memory; without it, there's nothing to show.
        redirect: (_, state) => state.extra == null ? AppRoutes.home : null,
        pageBuilder: (_, state) {
          final file = state.extra! as ({String name, Uint8List bytes});
          return _slideUp(
            state,
            ImportScreen(name: file.name, bytes: file.bytes),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.search,
        pageBuilder: (_, state) => _fade(state, const SearchScreen()),
      ),
      GoRoute(
        path: AppRoutes.obsidia,
        pageBuilder: (_, state) => _slideUp(
          state,
          AssistantScreen(initialAsk: state.uri.queryParameters['ask']),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (_, state) => _slideUp(state, const SettingsScreen()),
      ),
      GoRoute(
        path: AppRoutes.changePin,
        pageBuilder: (_, state) => _slideUp(state, const ChangePinScreen()),
      ),
      GoRoute(
        path: AppRoutes.backup,
        pageBuilder: (_, state) => _slideUp(state, const BackupScreen()),
      ),
      GoRoute(
        path: AppRoutes.restore,
        pageBuilder: (_, state) => _slideUp(state, const RestoreScreen()),
      ),
      GoRoute(
        path: AppRoutes.memoryViewPattern,
        pageBuilder: (_, state) => _fade(
          state,
          MemoryViewerScreen(
            initialId: int.parse(state.pathParameters['id']!),
            favoritesOnly: state.uri.queryParameters['filter'] == 'favorites',
            folderId: int.tryParse(state.uri.queryParameters['folder'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.passwordNew,
        pageBuilder: (_, state) =>
            _slideUp(state, const PasswordEditorScreen()),
      ),
      GoRoute(
        path: AppRoutes.passwordEditPattern,
        pageBuilder: (_, state) => _slideUp(
          state,
          PasswordEditorScreen(
            entryId: int.tryParse(state.pathParameters['id']!),
          ),
        ),
      ),
    ],
  );
});

CustomTransitionPage<void> _slideUp(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: curved.drive(
            Tween(begin: const Offset(0, 0.08), end: Offset.zero),
          ),
          child: child,
        ),
      );
    },
  );
}

StatefulShellBranch _tab(
  String path,
  Widget screen, {
  List<RouteBase> routes = const [],
}) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => screen, routes: routes)],
  );
}

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}
