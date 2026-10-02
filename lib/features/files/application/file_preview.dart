import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/documents/csv_parser.dart';
import '../../../core/documents/office_reader.dart';
import '../../../core/storage/encrypted_media_store.dart';
import '../domain/vault_file.dart';

/// A file decrypted and made ready to show.
sealed class PreviewContent {
  const PreviewContent();
}

class PdfContent extends PreviewContent {
  const PdfContent(this.bytes);
  final Uint8List bytes;
}

class TextContent extends PreviewContent {
  const TextContent(this.text, {this.truncated = false});
  final String text;

  /// Only the start of a very long file is shown.
  final bool truncated;
}

class TableContent extends PreviewContent {
  const TableContent(this.sheets);
  final List<Sheet> sheets;
}

class ImageContent extends PreviewContent {
  const ImageContent(this.bytes);
  final Uint8List bytes;
}

/// The file couldn't be read here (damaged, password-protected…).
class UnreadableContent extends PreviewContent {
  const UnreadableContent();
}

typedef PreviewKey = ({String fileId, FilePreview kind});

/// Decrypts a file and prepares it for its preview. Released as soon as
/// the viewer closes, so plaintext doesn't linger in memory.
final filePreviewProvider = FutureProvider.autoDispose
    .family<PreviewContent, PreviewKey>((ref, key) async {
      final bytes = await ref.read(mediaStoreProvider).readFile(key.fileId);
      if (key.kind == FilePreview.pdf) await pdfrxFlutterInitialize();
      try {
        return switch (key.kind) {
          FilePreview.pdf => PdfContent(bytes),
          FilePreview.image => ImageContent(bytes),
          FilePreview.text => _text(bytes),
          FilePreview.csv => await Isolate.run(
            () => TableContent([
              Sheet(
                name: 'Sheet',
                rows: _pad(
                  CsvParser.parse(utf8.decode(bytes, allowMalformed: true)),
                ),
              ),
            ]),
          ),
          FilePreview.xlsx => await Isolate.run(
            () => TableContent(OfficeReader.xlsxSheets(bytes)),
          ),
          FilePreview.docx => await Isolate.run(
            () => TextContent(OfficeReader.docxText(bytes)),
          ),
          FilePreview.none => const UnreadableContent(),
        };
      } on Object {
        return const UnreadableContent();
      }
    });

const _maxTextChars = 300000;

TextContent _text(Uint8List bytes) {
  final text = utf8.decode(bytes, allowMalformed: true);
  return text.length > _maxTextChars
      ? TextContent(text.substring(0, _maxTextChars), truncated: true)
      : TextContent(text);
}

/// Every row as wide as the widest, so the table lines up.
List<List<String>> _pad(List<List<String>> rows) {
  if (rows.isEmpty) return rows;
  final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
  return [
    for (final row in rows) [...row, ...List.filled(width - row.length, '')],
  ];
}
