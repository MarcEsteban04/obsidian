import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/core/documents/csv_parser.dart';

void main() {
  test('reads plain rows', () {
    expect(CsvParser.parse('a,b,c\n1,2,3\n'), [
      ['a', 'b', 'c'],
      ['1', '2', '3'],
    ]);
  });

  test('handles quotes, escaped quotes and line breaks inside quotes', () {
    expect(
      CsvParser.parse('name,note\r\n"Doe, Jane","said ""hi""\nthen left"'),
      [
        ['name', 'note'],
        ['Doe, Jane', 'said "hi"\nthen left'],
      ],
    );
  });

  test('guesses semicolons and tabs, and drops a byte-order mark', () {
    final bom = String.fromCharCode(0xFEFF);
    expect(CsvParser.parse('${bom}a;b\n1;2'), [
      ['a', 'b'],
      ['1', '2'],
    ]);
    final tab = String.fromCharCode(9);
    expect(CsvParser.parse('a${tab}b'), [
      ['a', 'b'],
    ]);
  });

  test('skips blank lines and stops at maxRows', () {
    expect(CsvParser.parse('a\n\nb\nc', maxRows: 2), [
      ['a'],
      ['b'],
    ]);
  });
}
