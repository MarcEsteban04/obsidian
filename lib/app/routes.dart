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
  static const passwordNew = '/password/new';
  static const passwordEditPattern = '/password/:id';
  static String passwordEdit(int id) => '/password/$id';
  static const settings = '/settings';
  static const changePin = '/settings/pin';
  static const backup = '/settings/backup';
  static const restore = '/settings/restore';
  static const memoryViewPattern = '/memory/:id';

  /// Opens a photo; the viewer pages only through favorites, or only
  /// through one folder, when asked.
  static String memoryView(
    int id, {
    bool favoritesOnly = false,
    int? folderId,
  }) => Uri(
    path: '/memory/$id',
    queryParameters: {
      if (favoritesOnly) 'filter': 'favorites',
      if (folderId != null) 'folder': '$folderId',
    },
  ).toString();

  // Folder pages sit inside the Photos tab, so the nav bar stays.
  static const memoryFolderPattern = 'folder/:id';
  static String memoryFolder(int id) => '/memories/folder/$id';

  /// Screens reachable before a PIN exists.
  static const onboarding = {welcome, setup};
}
