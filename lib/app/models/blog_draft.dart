class BlogDraft {
  const BlogDraft({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.document,
    required this.tags,
    required this.category,
    required this.updatedAt,
    this.cover,
    this.publishedAt,
  });

  factory BlogDraft.fromJson(Map<String, dynamic> json) => BlogDraft(
    id: json['id'] as String,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String,
    document: List<Map<String, dynamic>>.from(
      (json['document'] as List).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    ),
    tags: List<String>.from(json['tags'] as List),
    category: json['category'] as String,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    cover: json['cover'] as String?,
    publishedAt: json['publishedAt'] == null
        ? null
        : DateTime.parse(json['publishedAt'] as String),
  );

  final String id;
  final String title;
  final String subtitle;
  final List<Map<String, dynamic>> document;
  final List<String> tags;
  final String category;
  final String? cover;
  final DateTime updatedAt;
  final DateTime? publishedAt;

  Map<String, dynamic> toJson() => {
    'version': 2,
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'document': document,
    'tags': tags,
    'category': category,
    'cover': cover,
    'updatedAt': updatedAt.toIso8601String(),
    'publishedAt': publishedAt?.toIso8601String(),
  };
}
