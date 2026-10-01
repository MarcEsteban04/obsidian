/// Helpers for the URLs people paste and type.
abstract final class UrlUtils {
  static final _hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');

  /// Trims input and assumes `https://` when no scheme was typed.
  static String normalize(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || _hasScheme.hasMatch(trimmed)) return trimmed;
    return 'https://$trimmed';
  }

  /// Whether [input] is a web address worth saving.
  static bool isValid(String input) {
    final uri = Uri.tryParse(normalize(input));
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return false;
    }
    return uri.host.contains('.') || uri.host == 'localhost';
  }

  /// Host without a leading `www.`, e.g. `github.com`.
  static String hostOf(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return url;
    return host.startsWith('www.') ? host.substring(4) : host;
  }
}
