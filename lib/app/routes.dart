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

  // The wallet hangs off Home too; a card opens above it.
  static const wallet = '/wallet';
  static const walletPattern = 'wallet';
  static const cardNew = '/card/new';
  static const cardViewPattern = '/card/:id';
  static String cardView(int id) => '/card/$id';
  static const cardEditPattern = '/card/:id/edit';
  static String cardEdit(int id) => '/card/$id/edit';

  /// A card full screen, to hold up at a counter; [back] starts on the
  /// back side.
  static const cardShowPattern = '/card/:id/show';
  static String cardShow(int id, {bool back = false}) => Uri(
    path: '/card/$id/show',
    queryParameters: {if (back) 'side': 'back'},
  ).toString();

  // Files hang off Home too; a file opens above it.
  static const files = '/files';
  static const filesPattern = 'files';
  static const fileViewPattern = '/file/:id';
  static String fileView(int id) => '/file/$id';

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
