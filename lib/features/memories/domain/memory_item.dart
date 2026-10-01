/// A saved photo. The pixels live encrypted on disk under [fileId].
class MemoryItem {
  const MemoryItem({
    this.id,
    required this.fileId,
    this.caption = '',
    this.isFavorite = false,
    this.folderId,
    required this.width,
    required this.height,
    required this.sizeBytes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the memory has been stored.
  final int? id;
  final String fileId;
  final String caption;
  final bool isFavorite;

  /// The folder this photo is filed in, or null when unsorted.
  final int? folderId;
  final int width;
  final int height;
  final int sizeBytes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get aspectRatio => height == 0 ? 1 : width / height;

  /// [folderId] is a function so it can be cleared back to null.
  MemoryItem copyWith({
    int? id,
    String? caption,
    bool? isFavorite,
    int? Function()? folderId,
    DateTime? updatedAt,
  }) {
    return MemoryItem(
      id: id ?? this.id,
      fileId: fileId,
      caption: caption ?? this.caption,
      isFavorite: isFavorite ?? this.isFavorite,
      folderId: folderId != null ? folderId() : this.folderId,
      width: width,
      height: height,
      sizeBytes: sizeBytes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
