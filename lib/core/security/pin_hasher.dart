import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Hashes PINs with PBKDF2-HMAC-SHA256 and a random salt.
///
/// Encoded format: `v1$<iterations>$<salt b64>$<hash b64>`.
abstract final class PinHasher {
  static const _iterations = 60000;
  static const _saltLength = 16;

  static Future<String> hash(String pin) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final digest = await Isolate.run(() => _derive(pin, salt, _iterations));
    return [
      'v1',
      _iterations,
      base64Encode(salt),
      base64Encode(digest),
    ].join(r'$');
  }

  static Future<bool> verify(String pin, String encoded) async {
    final parts = encoded.split(r'$');
    if (parts.length != 4 || parts[0] != 'v1') return false;

    final iterations = int.parse(parts[1]);
    final salt = base64Decode(parts[2]);
    final expected = base64Decode(parts[3]);
    final actual = await Isolate.run(() => _derive(pin, salt, iterations));
    return _constantTimeEquals(actual, expected);
  }

  static Future<List<int>> _derive(
    String pin,
    List<int> salt,
    int iterations,
  ) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
