import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/capsules/domain/capsule.dart';
import 'package:obsidian/features/capsules/domain/capsule_time.dart';
import 'package:obsidian/features/trash/domain/trash_entry.dart';

void main() {
  final sealedOn = DateTime(2026, 10, 3);
  final opensOn = DateTime(2027, 10, 3);
  final capsule = Capsule(
    id: 1,
    title: 'Letter to me',
    unlockAt: opensOn,
    createdAt: sealedOn,
  );

  group('Capsule.stateAt', () {
    test('is sealed until the day it opens', () {
      expect(
        capsule.stateAt(opensOn.subtract(const Duration(seconds: 1))),
        CapsuleState.sealed,
      );
    });

    test('is ready from that moment on', () {
      expect(capsule.stateAt(opensOn), CapsuleState.ready);
      expect(
        capsule.stateAt(opensOn.add(const Duration(days: 400))),
        CapsuleState.ready,
      );
    });

    test('is opened once opened, whatever the date', () {
      final opened = capsule.copyWith(openedAt: opensOn);
      expect(opened.stateAt(sealedOn), CapsuleState.opened);
    });
  });

  test('progress runs from 0 at sealing to 1 at opening', () {
    expect(capsule.progressAt(sealedOn), 0);
    expect(capsule.progressAt(DateTime(2027, 4, 3)), closeTo(0.5, 0.01));
    expect(capsule.progressAt(opensOn.add(const Duration(days: 9))), 1);
  });

  group('CapsuleTime', () {
    test('says how long is left in friendly units', () {
      expect(CapsuleTime.until(const Duration(days: 400)), 'in 1 year 1 month');
      expect(CapsuleTime.until(const Duration(days: 365)), 'in 1 year');
      expect(
        CapsuleTime.until(const Duration(days: 364, hours: 20)),
        'in 1 year',
      );
      expect(CapsuleTime.until(const Duration(days: 182)), 'in 6 months');
      expect(CapsuleTime.until(const Duration(days: 90)), 'in 3 months');
      expect(CapsuleTime.until(const Duration(days: 23)), 'in 23 days');
      expect(CapsuleTime.until(const Duration(days: 1)), 'in 1 day');
      expect(
        CapsuleTime.until(const Duration(hours: 5, minutes: 12)),
        'in 5 h 12 min',
      );
      expect(CapsuleTime.until(const Duration(minutes: 42)), 'in 42 min');
      expect(
        CapsuleTime.until(const Duration(seconds: 20)),
        'in under a minute',
      );
    });

    test('can drop the "in"', () {
      expect(
        CapsuleTime.until(const Duration(days: 2), prefix: false),
        '2 days',
      );
    });
  });

  group('TrashEntry', () {
    final deletedAt = DateTime(2026, 10, 3, 12);
    final entry = TrashEntry(
      kind: TrashKind.note,
      id: 1,
      title: 'Wi-Fi',
      subtitle: 'Note',
      deletedAt: deletedAt,
      item: Object(),
    );

    test('is erased 30 days after deleting', () {
      expect(entry.erasesAt, DateTime(2026, 11, 2, 12));
    });

    test('counts days left, never below zero', () {
      expect(entry.daysLeftAt(deletedAt), 30);
      expect(entry.daysLeftAt(DateTime(2026, 11, 1, 12)), 1);
      expect(entry.daysLeftAt(DateTime(2026, 12, 1)), 0);
    });

    test('remaining share goes from 1 to 0', () {
      expect(entry.remainingAt(deletedAt), 1);
      expect(entry.remainingAt(DateTime(2026, 12, 1)), 0);
    });
  });
}
