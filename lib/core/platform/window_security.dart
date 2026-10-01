import 'package:flutter/services.dart';

/// Native window protection (Android `FLAG_SECURE`).
abstract final class WindowSecurity {
  static const _channel = MethodChannel('obsidian/window');

  /// When on, the app shows blank in the recents switcher and screenshots
  /// and screen recordings come out black.
  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } on MissingPluginException {
      // Not on Android; nothing to do.
    }
  }
}
