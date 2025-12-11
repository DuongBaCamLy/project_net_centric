class Manga {
  final String id;
  final String title;
  final String author;
  final String status;
  final int totalChapters;
  final String description;
  final bool isFollowed;

  Manga({
    required this.id,
    required this.title,
    required this.author,
    required this.status,
    required this.totalChapters,
    required this.description,
    this.isFollowed = false,
  });

  factory Manga.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['manga_id'] ?? json['mangaId'] ?? '';

    return Manga(
      id: rawId.toString(),
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      status: json['status'] ?? '',
      totalChapters: (json['total_chapters'] ?? 0) as int,
      description: json['description'] ?? '',
      isFollowed: json['is_followed'] ?? false,
    );
  }
}
