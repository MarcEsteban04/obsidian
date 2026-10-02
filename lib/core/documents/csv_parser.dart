/// Reads CSV (RFC 4180): commas, semicolons or tabs, quoted fields with ""
/// for a quote, and line breaks inside quotes.
abstract final class CsvParser {
  /// The byte-order mark Excel puts at the start of UTF-8 CSVs.
  static final _bom = String.fromCharCode(0xFEFF);

  /// Rows of cells, stopping after [maxRows]. The separator is guessed from
  /// the first line (Excel in many locales writes semicolons; TSV, tabs).
  static List<List<String>> parse(String source, {int maxRows = 1000}) {
    final text = source.startsWith(_bom) ? source.substring(1) : source;
    final firstLine = text.split('\n').first;
    var separator = ',';
    for (final candidate in [';', String.fromCharCode(9)]) {
      if (candidate.allMatches(firstLine).length >
          separator.allMatches(firstLine).length) {
        separator = candidate;
      }
    }

    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;

    void endCell() {
      row.add(cell.toString());
      cell.clear();
    }

    void endRow() {
      endCell();
      // Skip blank lines, but keep rows that are just empty cells.
      if (row.length > 1 || row.first.isNotEmpty) rows.add(row);
      row = <String>[];
    }

    for (var i = 0; i < text.length && rows.length < maxRows; i++) {
      final c = text[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(c);
        }
      } else if (c == '"' && cell.isEmpty) {
        quoted = true;
      } else if (c == separator) {
        endCell();
      } else if (c == '\n') {
        endRow();
      } else if (c != '\r') {
        cell.write(c);
      }
    }
    if (rows.length < maxRows && (cell.isNotEmpty || row.isNotEmpty)) endRow();
    return rows;
  }
}
