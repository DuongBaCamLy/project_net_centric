// lib/models/library_item.dart
class LibraryItem {
  final String mangaId;
  final String title;
  final String author;
  final int currentChapter;
  final int? totalChapters;
  final DateTime? updatedAt;

  LibraryItem({
    required this.mangaId,
    required this.title,
    required this.author,
    required this.currentChapter,
    this.totalChapters,
    this.updatedAt,
  });

  factory LibraryItem.fromJson(Map<String, dynamic> json) {
    return LibraryItem(
      mangaId: json['manga_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      author: json['author']?.toString() ?? '',
      currentChapter: (json['current_chapter'] ?? 0) as int,
      totalChapters: json['total_chapters'] == null
          ? null
          : (json['total_chapters'] as num).toInt(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}
