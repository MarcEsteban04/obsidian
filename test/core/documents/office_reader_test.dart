import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/core/documents/office_reader.dart';

Uint8List _zip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((path, content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  test('docxText keeps paragraphs, tabs and breaks', () {
    final docx = _zip({
      'word/document.xml':
          '<w:document xmlns:w="http://schemas.openxmlformats.org/'
          'wordprocessingml/2006/main"><w:body>'
          '<w:p><w:r><w:t>Lease </w:t></w:r><w:r><w:t>agreement</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>Rent:</w:t><w:tab/><w:t>12,000</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>Line one</w:t><w:br/><w:t>Line two</w:t></w:r></w:p>'
          '</w:body></w:document>',
    });
    expect(
      OfficeReader.docxText(docx),
      'Lease agreement\nRent:\t12,000\nLine one\nLine two',
    );
  });

  test('xlsxSheets reads shared strings, numbers and gaps by sheet', () {
    final xlsx = _zip({
      'xl/workbook.xml':
          '<workbook xmlns:r="http://schemas.openxmlformats.org/'
          'officeDocument/2006/relationships"><sheets>'
          '<sheet name="Budget" sheetId="1" r:id="rId1"/>'
          '</sheets></workbook>',
      'xl/_rels/workbook.xml.rels':
          '<Relationships><Relationship Id="rId1" '
          'Target="worksheets/sheet1.xml"/></Relationships>',
      'xl/sharedStrings.xml':
          '<sst><si><t>Item</t></si><si><t>Rent</t></si></sst>',
      'xl/worksheets/sheet1.xml':
          '<worksheet><sheetData>'
          '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="inlineStr">'
          '<is><t>Cost</t></is></c></row>'
          '<row r="2"><c r="A2" t="s"><v>1</v></c><c r="C2"><v>12000.0</v></c>'
          '</row></sheetData></worksheet>',
    });
    final sheets = OfficeReader.xlsxSheets(xlsx);
    expect(sheets.single.name, 'Budget');
    expect(sheets.single.rows, [
      ['Item', '', 'Cost'],
      ['Rent', '', '12000'],
    ]);
  });

  test('throws UnreadableOffice for anything that is not one', () {
    expect(
      () => OfficeReader.docxText(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<UnreadableOffice>()),
    );
    expect(
      () => OfficeReader.xlsxSheets(_zip({'hello.txt': 'hi'})),
      throwsA(isA<UnreadableOffice>()),
    );
  });
}
