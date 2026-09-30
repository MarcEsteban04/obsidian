import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/application/auth_state.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/pin_setup_screen.dart';
import '../features/home/presentation/home_screen.dart';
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
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (_, state) => _fade(state, const HomeScreen()),
      ),
    ],
  );
});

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
