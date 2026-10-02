import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/trash/domain/trash_entry.dart';

void main() {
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
}
