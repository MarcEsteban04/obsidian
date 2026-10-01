/// A named folder that groups memories.
class MemoryFolder {
  const MemoryFolder({
    this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the folder has been stored.
  final int? id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  MemoryFolder copyWith({int? id, String? name, DateTime? updatedAt}) {
    return MemoryFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
