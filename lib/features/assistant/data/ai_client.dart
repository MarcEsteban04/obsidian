import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'ai_providers.dart';

final aiClientProvider = Provider<AiClient>(
  (ref) => AiClient(AiProviders.configured),
);

/// A message in the shape chat-completion APIs expect.
typedef AiMessage = ({String role, String content});

/// No provider could answer.
class AiUnavailable implements Exception {
  const AiUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Streams chat replies from the first provider that answers, falling
/// back to the next one if a provider fails before its first word.
class AiClient {
  AiClient(this._providers, {http.Client Function()? httpClient})
    : _httpClient = httpClient ?? http.Client.new;

  final List<AiProvider> _providers;
  final http.Client Function() _httpClient;

  static const _connectTimeout = Duration(seconds: 25);

  /// Reading a long document can take a while.
  static const _jsonTimeout = Duration(seconds: 120);

  /// One-shot request for a JSON object, e.g. extracting items from an
  /// imported file. With [images] (JPEG bytes), only providers that can
  /// see images are tried. Returns the raw JSON text.
  Future<String> completeJson({
    required String system,
    required String user,
    List<Uint8List> images = const [],
  }) async {
    final providers = images.isEmpty
        ? _providers
        : _providers.where((p) => p.vision).toList();
    if (providers.isEmpty) {
      throw AiUnavailable(
        images.isEmpty
            ? 'No API key is set up for Obsidia.'
            : 'Reading images needs a Gemini or OpenAI key.',
      );
    }

    final content = images.isEmpty
        ? user
        : [
            {'type': 'text', 'text': user},
            for (final image in images)
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:image/jpeg;base64,${base64Encode(image)}',
                },
              },
          ];

    Object? lastError;
    for (final provider in providers) {
      final client = _httpClient();
      try {
        final response = await client
            .post(
              provider.chatUri,
              headers: {
                'Authorization': 'Bearer ${provider.apiKey}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': provider.model,
                'reasoning_effort': 'low',
                'response_format': {'type': 'json_object'},
                'messages': [
                  {'role': 'system', 'content': system},
                  {'role': 'user', 'content': content},
                ],
              }),
            )
            .timeout(_jsonTimeout);
        final body = utf8.decode(response.bodyBytes);
        if (response.statusCode != 200) {
          lastError = AiUnavailable(
            '${provider.name} answered ${response.statusCode}: '
            '${_errorMessage(body)}',
          );
          continue;
        }
        final json = jsonDecode(body) as Map<String, Object?>;
        final message = ((json['choices'] as List).first as Map)['message'];
        final text = (message as Map)['content'] as String?;
        if (text != null && text.trim().isNotEmpty) return text;
        lastError = AiUnavailable('${provider.name} sent an empty reply.');
      } on Object catch (error) {
        lastError = error;
      } finally {
        client.close();
      }
    }
    throw lastError is AiUnavailable
        ? lastError
        : const AiUnavailable("Couldn't reach Obsidia. Check your connection.");
  }

  /// Yields the reply in pieces as they arrive. Cancel the subscription to
  /// stop generating.
  Stream<String> stream(List<AiMessage> messages) async* {
    if (_providers.isEmpty) {
      throw const AiUnavailable('No API key is set up for Obsidia.');
    }

    Object? lastError;
    for (final provider in _providers) {
      var started = false;
      try {
        await for (final piece in _streamFrom(provider, messages)) {
          started = true;
          yield piece;
        }
        if (started) return;
        lastError = AiUnavailable('${provider.name} sent an empty reply.');
      } on Object catch (error) {
        // Once words are on screen, switching providers would garble them.
        if (started) rethrow;
        lastError = error;
      }
    }
    throw lastError is AiUnavailable
        ? lastError
        : const AiUnavailable("Couldn't reach Obsidia. Check your connection.");
  }

  Stream<String> _streamFrom(
    AiProvider provider,
    List<AiMessage> messages,
  ) async* {
    final client = _httpClient();
    try {
      final request = http.Request('POST', provider.chatUri)
        ..headers.addAll({
          'Authorization': 'Bearer ${provider.apiKey}',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode({
          'model': provider.model,
          'stream': true,
          // Snappy answers; this is a helper, not a research tool.
          'reasoning_effort': 'low',
          'messages': [
            for (final m in messages) {'role': m.role, 'content': m.content},
          ],
        });

      final response = await client.send(request).timeout(_connectTimeout);
      if (response.statusCode != 200) {
        final body = await response.stream.bytesToString();
        throw AiUnavailable(
          '${provider.name} answered ${response.statusCode}: '
          '${_errorMessage(body)}',
        );
      }

      // Server-sent events: one `data: {json}` line per chunk.
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (!line.startsWith('data:')) continue;
        final data = line.substring(5).trim();
        if (data == '[DONE]') break;
        final piece = _deltaOf(data);
        if (piece != null && piece.isNotEmpty) yield piece;
      }
    } finally {
      client.close();
    }
  }

  static String? _deltaOf(String data) {
    try {
      final json = jsonDecode(data) as Map<String, Object?>;
      final choices = json['choices'] as List?;
      if (choices == null || choices.isEmpty) return null;
      final delta = (choices.first as Map)['delta'] as Map?;
      // Only the answer; some models also stream their reasoning separately.
      return delta?['content'] as String?;
    } on FormatException {
      return null;
    }
  }

  static String _errorMessage(String body) {
    try {
      final json = jsonDecode(body);
      final error = json is List ? json.first['error'] : json['error'];
      return (error?['message'] as String?) ?? 'unknown error';
    } on Object {
      return 'unknown error';
    }
  }
}
