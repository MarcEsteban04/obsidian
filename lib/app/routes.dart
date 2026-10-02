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

  // Notes hang off Home (keeping the nav bar); a note opens above it.
  static const notes = '/notes';
  static const notesPattern = 'notes';
  static const noteNew = '/note/new';
  static const noteViewPattern = '/note/:id';
  static String noteView(int id) => '/note/$id';
  static const noteEditPattern = '/note/:id/edit';
  static String noteEdit(int id) => '/note/$id/edit';

  // Time capsules hang off Home too; a capsule opens above it.
  static const capsules = '/capsules';
  static const capsulesPattern = 'capsules';
  static const capsuleNew = '/capsule/new';
  static const capsuleViewPattern = '/capsule/:id';
  static String capsuleView(int id) => '/capsule/$id';

  static const trash = '/trash';

  static const search = '/search';

  /// Import a file; the picked name and bytes travel as the route's extra.
  static const importFile = '/import';

  /// Obsidia, the assistant; [ask] is sent as the first message.
  static const obsidia = '/obsidia';
  static String obsidiaAsk(String ask) =>
      Uri(path: obsidia, queryParameters: {'ask': ask}).toString();

  // Folder pages sit inside the Photos tab, so the nav bar stays.
  static const memoryFolderPattern = 'folder/:id';
  static String memoryFolder(int id) => '/memories/folder/$id';

  /// Screens reachable before a PIN exists.
  static const onboarding = {welcome, setup};
}
