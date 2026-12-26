/// A single image entry in a dashboard theme row (e.g. the horror row),
/// stored in the Appwrite `theme_rows` table. The image bytes live in R2;
/// [imageUrl] is the public CDN URL and [imageKey] the R2 object key.
class ThemeRow {
  ThemeRow({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.imageKey,
    required this.theme,
    required this.sortOrder,
    this.isActive = true,
  });

  final String id;
  final String title;
  final String imageUrl;
  final String imageKey;
  final String theme;
  final int sortOrder;
  bool isActive;

  factory ThemeRow.fromJson(Map<String, dynamic> json) {
    return ThemeRow(
      id: json[r'$id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      imageUrl: json['image_url']?.toString() ?? '',
      imageKey: json['image_key']?.toString() ?? '',
      theme: json['theme']?.toString() ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
