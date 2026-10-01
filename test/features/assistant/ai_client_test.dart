import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obsidian/features/assistant/data/ai_client.dart';
import 'package:obsidian/features/assistant/data/ai_providers.dart';

const _first = AiProvider(
  name: 'First',
  baseUrl: 'https://first.test/v1',
  model: 'm1',
  apiKey: 'k1',
);
const _second = AiProvider(
  name: 'Second',
  baseUrl: 'https://second.test/v1',
  model: 'm2',
  apiKey: 'k2',
);

const _question = [(role: 'user', content: 'hi')];

/// A server-sent-events body streaming [pieces] as chat deltas.
http.StreamedResponse _sse(List<String> pieces) {
  final events = [
    for (final p in pieces)
      'data: ${jsonEncode({
        'choices': [
          {
            'delta': {'content': p},
          },
        ],
      })}\n\n',
    // Reasoning deltas carry no content and must be skipped.
    'data: {"choices":[{"delta":{"reasoning":"hmm"}}]}\n\n',
    'data: [DONE]\n\n',
  ];
  return http.StreamedResponse(
    Stream.fromIterable([for (final e in events) utf8.encode(e)]),
    200,
  );
}

void main() {
  test('streams the reply in pieces, ignoring reasoning', () async {
    final client = AiClient(
      [_first],
      httpClient: () =>
          MockClient.streaming((_, _) async => _sse(['Hel', 'lo'])),
    );
    expect(await client.stream(_question).toList(), ['Hel', 'lo']);
  });

  test('falls back to the next provider when one fails', () async {
    final asked = <String>[];
    final client = AiClient(
      [_first, _second],
      httpClient: () => MockClient.streaming((request, _) async {
        asked.add(request.url.host);
        if (request.url.host == 'first.test') {
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"error":{"message":"busy"}}')),
            503,
          );
        }
        return _sse(['From second']);
      }),
    );

    expect(await client.stream(_question).join(), 'From second');
    expect(asked, ['first.test', 'second.test']);
  });

  test('only reaches the last provider once the others hit limits', () async {
    const last = AiProvider(
      name: 'Last',
      baseUrl: 'https://last.test/v1',
      model: 'm3',
      apiKey: 'k3',
    );
    final asked = <String>[];
    final client = AiClient(
      [_first, _second, last],
      httpClient: () => MockClient.streaming((request, _) async {
        asked.add(request.url.host);
        if (request.url.host == 'last.test') return _sse(['From last']);
        return http.StreamedResponse(
          Stream.value(utf8.encode('{"error":{"message":"rate limit"}}')),
          429,
        );
      }),
    );

    expect(await client.stream(_question).join(), 'From last');
    expect(asked, ['first.test', 'second.test', 'last.test']);
  });

  test('reports why when every provider fails', () async {
    final client = AiClient(
      [_first],
      httpClient: () => MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.value(utf8.encode('{"error":{"message":"bad key"}}')),
          401,
        ),
      ),
    );
    expect(
      client.stream(_question).toList(),
      throwsA(
        isA<AiUnavailable>().having(
          (e) => e.message,
          'message',
          contains('bad key'),
        ),
      ),
    );
  });

  test('sends the key as a bearer token and asks for a stream', () async {
    late http.BaseRequest seen;
    late Map<String, Object?> body;
    final client = AiClient(
      [_first],
      httpClient: () => MockClient.streaming((request, bodyStream) async {
        seen = request;
        body = jsonDecode(
          await utf8.decodeStream(bodyStream),
        ) as Map<String, Object?>;
        return _sse(['ok']);
      }),
    );
    await client.stream(_question).drain<void>();

    expect(seen.headers['Authorization'], 'Bearer k1');
    expect(body['model'], 'm1');
    expect(body['stream'], true);
  });
}
