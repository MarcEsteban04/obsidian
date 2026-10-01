/// Route paths used across the app.
abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const setup = '/setup';
  static const login = '/login';

  // Tabs of the unlocked shell.
  static const home = '/';
  static const links = '/links';
  static const memories = '/memories';
  static const passwords = '/passwords';

  // Full-screen editors shown above the shell.
  static const linkNew = '/link/new';
  static const linkEditPattern = '/link/:id';
  static String linkEdit(int id) => '/link/$id';

  /// Screens reachable before a PIN exists.
  static const onboarding = {welcome, setup};
}
