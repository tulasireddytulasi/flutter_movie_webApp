final class MdBlogDetails {
  const MdBlogDetails({
    this.category = '',
    this.title = '',
    this.coverUrl = '',
    this.summary = '',
  });

  final String category;
  final String title;
  final String coverUrl;
  final String summary;

  MdBlogDetails copyWith({
    String? category,
    String? title,
    String? coverUrl,
    String? summary,
  }) => MdBlogDetails(
    category: category ?? this.category,
    title: title ?? this.title,
    coverUrl: coverUrl ?? this.coverUrl,
    summary: summary ?? this.summary,
  );
}
