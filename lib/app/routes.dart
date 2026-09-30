/// Route paths used across the app.
abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const setup = '/setup';
  static const login = '/login';
  static const home = '/';

  /// Screens reachable before a PIN exists.
  static const onboarding = {welcome, setup};
}
