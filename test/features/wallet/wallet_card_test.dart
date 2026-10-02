import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/wallet/application/card_reader.dart';
import 'package:obsidian/features/wallet/domain/expiry_words.dart';
import 'package:obsidian/features/wallet/domain/wallet_card.dart';

void main() {
  final added = DateTime(2026, 1, 1);
  WalletCard card({DateTime? expiresOn, String number = ''}) => WalletCard(
    kind: CardKind.license,
    title: "Driver's licence",
    number: number,
    expiresOn: expiresOn,
    createdAt: added,
    updatedAt: added,
  );

  group('expiryAt', () {
    final now = DateTime(2026, 10, 3, 15);

    test('is none without a date', () {
      expect(card().expiryAt(now), CardExpiry.none);
    });

    test('stays valid through the whole expiry day', () {
      expect(
        card(expiresOn: DateTime(2026, 10, 3)).expiryAt(now),
        CardExpiry.soon,
      );
      expect(
        card(expiresOn: DateTime(2026, 10, 2)).expiryAt(now),
        CardExpiry.expired,
      );
    });

    test('is soon within 60 days, valid beyond', () {
      expect(
        card(expiresOn: DateTime(2026, 11, 20)).expiryAt(now),
        CardExpiry.soon,
      );
      expect(
        card(expiresOn: DateTime(2027, 3, 1)).expiryAt(now),
        CardExpiry.valid,
      );
    });
  });

  test('ExpiryWords says when, in friendly units', () {
    final now = DateTime(2026, 10, 3, 9);
    String? words(DateTime d) => ExpiryWords.of(card(expiresOn: d), now);

    expect(ExpiryWords.of(card(), now), isNull);
    expect(words(DateTime(2026, 10, 3)), 'Expires today');
    expect(words(DateTime(2026, 10, 4)), 'Expires tomorrow');
    expect(words(DateTime(2026, 10, 15)), 'Expires in 12 days');
    expect(words(DateTime(2027, 4, 3)), 'Expires in 6 months');
    expect(words(DateTime(2031, 5, 2)), 'Expires in 4 years');
    expect(words(DateTime(2026, 10, 2)), 'Expired yesterday');
    expect(words(DateTime(2026, 9, 1)), 'Expired 32 days ago');
  });

  test('maskedNumber shows only the last four', () {
    expect(card(number: '4111 1111 1111 4821').maskedNumber, '•••• 4821');
    expect(card(number: 'P1234567A').maskedNumber, '•••• 567A');
    expect(card(number: '123').maskedNumber, '•••');
    expect(card().maskedNumber, '');
  });

  test('CardKind.parse falls back to other', () {
    expect(CardKind.parse('passport'), CardKind.passport);
    expect(CardKind.parse('spaceship'), CardKind.other);
    expect(CardKind.parse(null), CardKind.other);
  });

  group('CardScan.fromJson', () {
    test('reads what Obsidia found', () {
      final scan = CardScan.fromJson({
        'kind': 'bank',
        'title': 'BPI Visa',
        'holder': 'JUAN DELA CRUZ',
        'number': '4111 1111 1111 4821',
        'expires_on': '2029-08-31',
        'details': '',
      });
      expect(scan.kind, CardKind.bank);
      expect(scan.title, 'BPI Visa');
      expect(scan.expiresOn, DateTime(2029, 8, 31));
      expect(scan.isEmpty, isFalse);
    });

    test('tolerates junk without inventing anything', () {
      final scan = CardScan.fromJson({
        'kind': 'spaceship',
        'title': 42,
        'expires_on': 'next year',
      });
      expect(scan.kind, isNull);
      expect(scan.title, '');
      expect(scan.expiresOn, isNull);
      expect(scan.isEmpty, isTrue);
    });
  });
}
