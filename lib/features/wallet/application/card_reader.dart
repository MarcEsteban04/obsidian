import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../assistant/data/ai_client.dart';
import '../../assistant/data/ai_providers.dart';
import '../domain/wallet_card.dart';

final cardReaderProvider = Provider<CardReader>(
  (ref) => CardReader(ref.read(aiClientProvider)),
);

/// What Obsidia read off a card's photos. Empty strings for anything it
/// couldn't see.
class CardScan {
  const CardScan({
    required this.kind,
    required this.title,
    required this.holder,
    required this.number,
    required this.expiresOn,
    required this.details,
  });

  final CardKind? kind;
  final String title;
  final String holder;
  final String number;
  final DateTime? expiresOn;
  final String details;

  bool get isEmpty =>
      title.isEmpty &&
      holder.isEmpty &&
      number.isEmpty &&
      expiresOn == null &&
      details.isEmpty;

  factory CardScan.fromJson(Map<String, Object?> json) {
    String field(String key) {
      final value = json[key];
      return value is String ? value.trim() : '';
    }

    final kind = field('kind');
    return CardScan(
      kind: CardKind.values.where((k) => k.name == kind).firstOrNull,
      title: field('title'),
      holder: field('holder'),
      number: field('number'),
      expiresOn: _date(field('expires_on')),
      details: field('details'),
    );
  }

  /// "2031-05-02" to a local date; anything else to null.
  static DateTime? _date(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value);
    if (match == null) return null;
    final [y, m, d] = [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }
}

/// Asks Obsidia to fill in a card's fields from photos of it.
class CardReader {
  CardReader(this._ai);

  final AiClient _ai;

  /// Reading photos needs a provider that can see images.
  static bool get available => AiProviders.configured.any((p) => p.vision);

  static const _system = '''
You read photos of an ID, passport, driver's licence, bank card or similar card that the user is saving in "Obsidian", their private vault app. Reply with ONLY this JSON object:
{"kind": "", "title": "", "holder": "", "number": "", "expires_on": "", "details": ""}
Rules:
- kind: one of id, passport, license, bank, health, membership, other.
- title: what a person would call the card, short: "Philippine passport", "BPI Visa", "UMID", "Gym membership".
- holder: the name on the card, as printed.
- number: the main card, document or licence number, exactly as printed, keeping its spaces or dashes.
- expires_on: the expiry or valid-until date as YYYY-MM-DD. A card showing only MM/YY expires on the last day of that month. "" if there is none.
- details: other useful facts, one per line as "Label: value", e.g. "Date of birth: 1990-05-02", "Issued: 2021-03-01", "Restrictions: A, B". Never include a CVV or security code.
- Copy exactly and never guess. Leave anything you can't read as "".''';

  /// [photos] are JPEG bytes: the front, then the back if there is one.
  Future<CardScan> read(List<Uint8List> photos) async {
    final raw = await _ai.completeJson(
      system: _system,
      user: photos.length > 1
          ? 'The first image is the front of the card, the second its back.'
          : 'The image is the front of the card.',
      images: photos,
    );
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    try {
      if (start < 0 || end <= start) throw const FormatException();
      return CardScan.fromJson(
        jsonDecode(raw.substring(start, end + 1)) as Map<String, Object?>,
      );
    } on Object {
      // Not JSON, or not the object asked for.
      throw const AiUnavailable(
        "Obsidia's answer couldn't be read. Try again.",
      );
    }
  }
}
