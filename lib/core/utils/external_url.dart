import 'package:url_launcher/url_launcher.dart';

/// Opens web addresses outside the app, in the user's browser.
abstract final class ExternalUrl {
  /// Returns false when the URL is malformed or nothing can open it.
  static Future<bool> open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
