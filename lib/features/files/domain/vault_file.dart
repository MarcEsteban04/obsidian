/// Broad kinds of file, for icons and filters.
enum FileFormat {
  pdf('PDF', 'PDFs'),
  spreadsheet('Spreadsheet', 'Sheets'),
  document('Document', 'Docs'),
  slides('Slides', 'Slides'),
  text('Text', 'Text'),
  image('Image', 'Images'),
  archive('Archive', 'Archives'),
  other('File', 'Other');

  const FileFormat(this.label, this.plural);

  final String label;
  final String plural;
}

/// How a file can be shown inside the app, if at all.
enum FilePreview { pdf, text, csv, xlsx, docx, image, none }

/// A file kept in the vault: the bytes are encrypted on disk under
/// [fileId]; the row only holds what's needed to list and find it.
class VaultFile {
  const VaultFile({
    this.id,
    required this.fileId,
    required this.name,
    required this.sizeBytes,
    this.note = '',
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the file has been stored.
  final int? id;
  final String fileId;

  /// The file name, extension included ("Lease 2026.pdf").
  final String name;
  final int sizeBytes;
  final String note;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Lower-case extension without the dot ("pdf"), or "".
  String get extension => extensionOf(name);

  /// The name without its extension, for titles.
  String get baseName {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  FileFormat get format => formatOf(extension);
  FilePreview get preview => previewOf(extension);
  String get mimeType => _mimeTypes[extension] ?? 'application/octet-stream';

  static String extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  static FileFormat formatOf(String ext) => switch (ext) {
    'pdf' => FileFormat.pdf,
    'xlsx' ||
    'xls' ||
    'csv' ||
    'tsv' ||
    'ods' ||
    'numbers' => FileFormat.spreadsheet,
    'docx' || 'doc' || 'odt' || 'rtf' || 'pages' => FileFormat.document,
    'pptx' || 'ppt' || 'odp' || 'key' => FileFormat.slides,
    'txt' ||
    'md' ||
    'json' ||
    'log' ||
    'xml' ||
    'yaml' ||
    'yml' => FileFormat.text,
    'html' || 'htm' || 'ini' || 'conf' => FileFormat.text,
    'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' || 'heic' => FileFormat.image,
    'zip' || 'rar' || '7z' || 'tar' || 'gz' => FileFormat.archive,
    _ => FileFormat.other,
  };

  static FilePreview previewOf(String ext) => switch (ext) {
    'pdf' => FilePreview.pdf,
    'csv' || 'tsv' => FilePreview.csv,
    'xlsx' => FilePreview.xlsx,
    'docx' => FilePreview.docx,
    'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' => FilePreview.image,
    _ when formatOf(ext) == FileFormat.text => FilePreview.text,
    _ => FilePreview.none,
  };

  static const _mimeTypes = {
    'pdf': 'application/pdf',
    'csv': 'text/csv',
    'tsv': 'text/tab-separated-values',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'xls': 'application/vnd.ms-excel',
    'ods': 'application/vnd.oasis.opendocument.spreadsheet',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'doc': 'application/msword',
    'odt': 'application/vnd.oasis.opendocument.text',
    'rtf': 'application/rtf',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'ppt': 'application/vnd.ms-powerpoint',
    'odp': 'application/vnd.oasis.opendocument.presentation',
    'txt': 'text/plain',
    'md': 'text/markdown',
    'json': 'application/json',
    'log': 'text/plain',
    'xml': 'text/xml',
    'yaml': 'text/plain',
    'yml': 'text/plain',
    'html': 'text/html',
    'htm': 'text/html',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'heic': 'image/heic',
    'zip': 'application/zip',
  };

  VaultFile copyWith({
    int? id,
    String? name,
    String? note,
    bool? isFavorite,
    DateTime? updatedAt,
  }) {
    return VaultFile(
      id: id ?? this.id,
      fileId: fileId,
      name: name ?? this.name,
      sizeBytes: sizeBytes,
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
