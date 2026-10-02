import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import '../../../core/documents/office_reader.dart';

enum DocumentKind { text, pdf, image }

/// A picked file, ready for Obsidia: its text, or pictures of it when
/// there's no text to read (photos, scanned PDFs).
class ImportedDocument {
  const ImportedDocument({
    required this.name,
    required this.kind,
    required this.sizeBytes,
    this.text = '',
    this.images = const [],
    this.pageCount,
    this.truncated = false,
    this.original,
  });

  final String name;
  final DocumentKind kind;
  final int sizeBytes;

  /// Extracted text (may be empty for images and scans).
  final String text;

  /// JPEGs for the AI to look at.
  final List<Uint8List> images;
  final int? pageCount;

  /// Only the first part of a long document is sent.
  final bool truncated;

  /// The image file itself, so it can also be kept in Photos.
  final Uint8List? original;
}

class UnreadableDocument implements Exception {
  const UnreadableDocument(this.message);

  final String message;
}

/// Turns a picked file into an [ImportedDocument], on-device.
abstract final class DocumentReader {
  static const textExtensions = {'txt', 'md', 'csv'};
  static const imageExtensions = {'jpg', 'jpeg', 'png', 'webp'};
  static const officeExtensions = {'docx', 'xlsx'};
  static const allExtensions = [
    ...textExtensions,
    'pdf',
    ...officeExtensions,
    ...imageExtensions,
  ];

  /// Big enough for real documents, small enough for one AI request.
  static const maxTextChars = 60000;
  static const maxPdfPages = 40;

  /// Scanned PDFs: how many pages get sent as pictures.
  static const maxScannedPages = 4;
  static const maxImageSide = 1600;

  static Future<ImportedDocument> read(String name, Uint8List bytes) async {
    final ext = p.extension(name).replaceFirst('.', '').toLowerCase();
    if (textExtensions.contains(ext)) return _text(name, bytes);
    if (ext == 'pdf') return _pdf(name, bytes);
    if (imageExtensions.contains(ext)) return _image(name, bytes);
    if (officeExtensions.contains(ext)) return _office(name, ext, bytes);
    throw const UnreadableDocument(
      'Pick a text file, PDF, Word or Excel file, or an image.',
    );
  }

  static ImportedDocument _text(String name, Uint8List bytes) =>
      _fromText(name, bytes, utf8.decode(bytes, allowMalformed: true));

  /// Word: its paragraphs. Excel: each sheet's rows, cells split by " | ".
  static Future<ImportedDocument> _office(
    String name,
    String ext,
    Uint8List bytes,
  ) async {
    try {
      final text = await Isolate.run(() {
        if (ext == 'docx') return OfficeReader.docxText(bytes);
        return [
          for (final sheet in OfficeReader.xlsxSheets(bytes)) ...[
            '--- Sheet: ${sheet.name} ---',
            for (final row in sheet.rows)
              if (row.any((c) => c.isNotEmpty)) row.join(' | '),
            '',
          ],
        ].join('\n');
      });
      return _fromText(name, bytes, text);
    } on UnreadableOffice {
      throw const UnreadableDocument(
        "Couldn't read this file. It may be damaged or password-protected.",
      );
    }
  }

  static ImportedDocument _fromText(String name, Uint8List bytes, String raw) {
    final (text, truncated) = _clip(raw);
    if (text.trim().isEmpty) {
      throw const UnreadableDocument('This file is empty.');
    }
    return ImportedDocument(
      name: name,
      kind: DocumentKind.text,
      sizeBytes: bytes.length,
      text: text,
      truncated: truncated,
    );
  }

  static Future<ImportedDocument> _pdf(String name, Uint8List bytes) async {
    await pdfrxFlutterInitialize();
    final PdfDocument document;
    try {
      document = await PdfDocument.openData(bytes, sourceName: name);
    } on Object {
      throw const UnreadableDocument(
        "Couldn't open this PDF. It may be damaged or password-protected.",
      );
    }

    try {
      final pages = document.pages;
      final buffer = StringBuffer();
      for (final page in pages.take(maxPdfPages)) {
        final text = (await page.loadText())?.fullText.trim() ?? '';
        if (text.isEmpty) continue;
        buffer
          ..writeln('--- Page ${page.pageNumber} ---')
          ..writeln(text)
          ..writeln();
      }
      final (text, clipped) = _clip(buffer.toString());

      // Next to no text: a scan. Let Obsidia look at the pages instead.
      final images = <Uint8List>[];
      if (text.replaceAll(RegExp(r'\s|-|Page \d+'), '').length < 40) {
        for (final page in pages.take(maxScannedPages)) {
          final scale = maxImageSide / page.width;
          final rendered = await page.render(
            fullWidth: page.width * scale,
            fullHeight: page.height * scale,
            backgroundColor: 0xFFFFFFFF,
          );
          if (rendered == null) continue;
          final raster = rendered.createImageNF();
          rendered.dispose();
          images.add(
            await Isolate.run(() => img.encodeJpg(raster, quality: 80)),
          );
        }
      }

      if (text.trim().isEmpty && images.isEmpty) {
        throw const UnreadableDocument("There's nothing readable in this PDF.");
      }
      return ImportedDocument(
        name: name,
        kind: DocumentKind.pdf,
        sizeBytes: bytes.length,
        text: images.isEmpty ? text : '',
        images: images,
        pageCount: pages.length,
        truncated: clipped || pages.length > maxPdfPages,
      );
    } finally {
      await document.dispose();
    }
  }

  static Future<ImportedDocument> _image(String name, Uint8List bytes) async {
    final jpeg = await Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final upright = img.bakeOrientation(decoded);
      final longest = upright.width > upright.height
          ? upright.width
          : upright.height;
      final scaled = longest <= maxImageSide
          ? upright
          : img.copyResize(
              upright,
              width: upright.width >= upright.height ? maxImageSide : null,
              height: upright.height > upright.width ? maxImageSide : null,
            );
      return img.encodeJpg(scaled, quality: 85);
    });
    if (jpeg == null) {
      throw const UnreadableDocument("Couldn't read this image.");
    }
    return ImportedDocument(
      name: name,
      kind: DocumentKind.image,
      sizeBytes: bytes.length,
      images: [jpeg],
      original: bytes,
    );
  }

  static (String, bool) _clip(String text) => text.length <= maxTextChars
      ? (text, false)
      : (text.substring(0, maxTextChars), true);
}
