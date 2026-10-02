import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// One worksheet of a spreadsheet.
class Sheet {
  const Sheet({required this.name, required this.rows});

  final String name;

  /// Cells by row, padded so every row is as wide as the widest.
  final List<List<String>> rows;
}

/// Something that isn't a readable Word or Excel file.
class UnreadableOffice implements Exception {
  const UnreadableOffice();
}

/// Reads the text out of Word (.docx) and Excel (.xlsx) files on-device.
/// Both are zips of XML; only the words and cell values are kept.
abstract final class OfficeReader {
  /// The document's paragraphs, one per line.
  static String docxText(Uint8List bytes, {int maxChars = 200000}) {
    final document = _xml(_unzip(bytes), 'word/document.xml');
    final out = StringBuffer();
    for (final paragraph in document.descendantElements) {
      if (paragraph.name.qualified != 'w:p') continue;
      for (final node in paragraph.descendantElements) {
        switch (node.name.qualified) {
          case 'w:t':
            out.write(node.innerText);
          case 'w:tab':
            out.write('\t');
          case 'w:br' || 'w:cr':
            out.write('\n');
        }
      }
      out.writeln();
      if (out.length > maxChars) break;
    }
    final text = out.toString().replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    return text.length > maxChars ? text.substring(0, maxChars) : text;
  }

  /// Every worksheet, each cut to [maxRows] by [maxColumns].
  static List<Sheet> xlsxSheets(
    Uint8List bytes, {
    int maxRows = 500,
    int maxColumns = 40,
  }) {
    final zip = _unzip(bytes);
    final shared = [
      if (zip.find('xl/sharedStrings.xml') != null)
        for (final si in _xml(zip, 'xl/sharedStrings.xml').descendantElements)
          if (si.name.local == 'si') _text(si),
    ];

    // Sheet names live in the workbook; their files, in its relationships.
    final targets = <String, String>{
      for (final rel in _xml(
        zip,
        'xl/_rels/workbook.xml.rels',
      ).descendantElements)
        if (rel.name.local == 'Relationship')
          rel.getAttribute('Id') ?? '': rel.getAttribute('Target') ?? '',
    };

    final sheets = <Sheet>[];
    for (final entry in _xml(zip, 'xl/workbook.xml').descendantElements) {
      if (entry.name.local != 'sheet') continue;
      final id = entry.attributes
          .where((a) => a.name.local == 'id')
          .firstOrNull
          ?.value;
      var target = targets[id] ?? '';
      if (target.isEmpty) continue;
      target = target.startsWith('/')
          ? target.substring(1)
          : 'xl/${target.replaceFirst(RegExp(r'^\./'), '')}';
      if (zip.find(target) == null) continue;
      sheets.add(
        Sheet(
          name: entry.getAttribute('name') ?? 'Sheet ${sheets.length + 1}',
          rows: _rows(_xml(zip, target), shared, maxRows, maxColumns),
        ),
      );
    }
    if (sheets.isEmpty) throw const UnreadableOffice();
    return sheets;
  }

  static List<List<String>> _rows(
    XmlDocument sheet,
    List<String> shared,
    int maxRows,
    int maxColumns,
  ) {
    final rows = <int, Map<int, String>>{};
    var nextRow = 0;
    for (final row in sheet.descendantElements) {
      if (row.name.local != 'row') continue;
      final r = (int.tryParse(row.getAttribute('r') ?? '') ?? nextRow + 1) - 1;
      nextRow = r + 1;
      if (r >= maxRows) break;
      var nextColumn = 0;
      for (final cell in row.childElements) {
        if (cell.name.local != 'c') continue;
        final column = _column(cell.getAttribute('r')) ?? nextColumn;
        nextColumn = column + 1;
        if (column >= maxColumns) continue;
        final value = _cellValue(cell, shared);
        if (value.isNotEmpty) (rows[r] ??= {})[column] = value;
      }
    }
    if (rows.isEmpty) return const [];

    final height = rows.keys.reduce((a, b) => a > b ? a : b) + 1;
    final width =
        rows.values
            .expand((cells) => cells.keys)
            .reduce((a, b) => a > b ? a : b) +
        1;
    return [
      for (var r = 0; r < height; r++)
        [for (var c = 0; c < width; c++) rows[r]?[c] ?? ''],
    ];
  }

  static String _cellValue(XmlElement cell, List<String> shared) {
    final type = cell.getAttribute('t');
    if (type == 'inlineStr') return _text(cell);
    final raw = cell.childElements
        .where((e) => e.name.local == 'v')
        .firstOrNull
        ?.innerText;
    if (raw == null) return '';
    return switch (type) {
      's' => shared.elementAtOrNull(int.tryParse(raw) ?? -1) ?? '',
      'b' => raw == '1' ? 'TRUE' : 'FALSE',
      'str' || 'e' => raw,
      // Whole numbers without a trailing ".0".
      _ => raw.endsWith('.0') ? raw.substring(0, raw.length - 2) : raw,
    };
  }

  /// "C12" to 2; null without a reference.
  static int? _column(String? ref) {
    if (ref == null) return null;
    var column = 0;
    for (final unit in ref.codeUnits) {
      if (unit < 65 || unit > 90) break;
      column = column * 26 + (unit - 64);
    }
    return column == 0 ? null : column - 1;
  }

  /// All the text runs inside [element], joined.
  static String _text(XmlElement element) => [
    for (final t in element.descendantElements)
      if (t.name.local == 't') t.innerText,
  ].join();

  static Archive _unzip(Uint8List bytes) {
    try {
      return ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const UnreadableOffice();
    }
  }

  static XmlDocument _xml(Archive zip, String path) {
    final file = zip.find(path);
    if (file == null) throw const UnreadableOffice();
    try {
      return XmlDocument.parse(utf8.decode(file.content, allowMalformed: true));
    } on Object {
      throw const UnreadableOffice();
    }
  }
}
