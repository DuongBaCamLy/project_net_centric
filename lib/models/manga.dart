class Manga {
  final String id;
  final String title;
  final String author;
  final String status;
  final int totalChapters;
  final String description;

  Manga({
    required this.id,
    required this.title,
    required this.author,
    required this.status,
    required this.totalChapters,
    required this.description,
  });

  factory Manga.fromJson(Map<String, dynamic> json) {
    return Manga(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      status: json['status'] ?? '',
      totalChapters: (json['total_chapters'] ?? 0) as int,
      description: json['description'] ?? '',
    );
  }
}
