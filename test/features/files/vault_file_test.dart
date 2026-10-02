import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/files/domain/vault_file.dart';

void main() {
  VaultFile file(String name) => VaultFile(
    fileId: 'x',
    name: name,
    sizeBytes: 1,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  test('sorts files into kinds by extension, case-insensitively', () {
    expect(file('Lease.PDF').format, FileFormat.pdf);
    expect(file('budget.xlsx').format, FileFormat.spreadsheet);
    expect(file('contacts.csv').format, FileFormat.spreadsheet);
    expect(file('CV.docx').format, FileFormat.document);
    expect(file('notes.txt').format, FileFormat.text);
    expect(file('photos.zip').format, FileFormat.archive);
    expect(file('README').format, FileFormat.other);
  });

  test('knows which files preview in the app', () {
    expect(file('a.pdf').preview, FilePreview.pdf);
    expect(file('a.csv').preview, FilePreview.csv);
    expect(file('a.xlsx').preview, FilePreview.xlsx);
    expect(file('a.docx').preview, FilePreview.docx);
    expect(file('a.json').preview, FilePreview.text);
    expect(file('a.xls').preview, FilePreview.none);
    expect(file('a.pptx').preview, FilePreview.none);
  });

  test('splits names and gives a mime type', () {
    expect(file('Tax return 2025.pdf').baseName, 'Tax return 2025');
    expect(file('.env').extension, '');
    expect(file('a.pdf').mimeType, 'application/pdf');
    expect(file('a.weird').mimeType, 'application/octet-stream');
  });
}
