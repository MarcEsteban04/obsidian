import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/import/domain/import_draft.dart';

void main() {
  test('reads links, logins and notes', () {
    final draft = ImportDraft.fromJson({
      'summary': 'Account details for home',
      'links': [
        {'title': 'Router', 'url': 'http://192.168.1.1', 'note': 'Admin page'},
      ],
      'logins': [
        {
          'title': 'Netflix',
          'username': 'me@example.com',
          'password': 'Tr0ub4dor&3',
          'website': 'netflix.com',
        },
      ],
      'notes': [
        {'title': 'Wi-Fi', 'body': 'Home-5G\nhunter22', 'sensitive': true},
      ],
    });

    expect(draft.summary, 'Account details for home');
    expect(draft.total, 3);
    expect(draft.logins.single.password, 'Tr0ub4dor&3');
    expect(draft.notes.single.sensitive, isTrue);
  });

  test('drops entries missing what makes them useful', () {
    final draft = ImportDraft.fromJson({
      'links': [
        {'title': 'No address'},
      ],
      'logins': [
        {'title': 'No password', 'username': 'me'},
      ],
      'notes': [
        {'title': 'Empty', 'body': '  '},
      ],
    });
    expect(draft.isEmpty, isTrue);
  });

  test('survives missing lists and odd types', () {
    final draft = ImportDraft.fromJson({
      'links': 'not a list',
      'logins': [42, null],
      'notes': [
        {'body': 12345},
      ],
    });
    expect(draft.links, isEmpty);
    expect(draft.logins, isEmpty);
    expect(draft.notes.single.body, '12345');
    expect(draft.notes.single.sensitive, isFalse);
  });

  test('a login without a title falls back to its website', () {
    final draft = ImportDraft.fromJson({
      'logins': [
        {'password': 'x', 'website': 'github.com'},
      ],
    });
    expect(draft.logins.single.title, 'github.com');
  });
}
