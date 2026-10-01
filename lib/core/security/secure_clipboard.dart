import 'dart:async';

import 'package:flutter/services.dart';

/// Copies secrets marked as sensitive (hidden from Android's clipboard
/// preview) and wipes them from the clipboard shortly after.
abstract final class SecureClipboard {
  static const clearAfter = Duration(seconds: 30);
  static const _channel = MethodChannel('obsidian/clipboard');

  static Timer? _timer;

  static Future<void> copySecret(String secret) async {
    try {
      await _channel.invokeMethod<void>('copySensitive', secret);
    } on MissingPluginException {
      // Not on Android: a plain copy still works.
      await Clipboard.setData(ClipboardData(text: secret));
    }
    _timer?.cancel();
    _timer = Timer(clearAfter, () async {
      // Only clear if the secret is still there, so we don't wipe something
      // the user copied since. Android hides the clipboard from apps in the
      // background; in that case clear anyway, since a secret is likelier.
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current == null || current.text == secret) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
  }
}
