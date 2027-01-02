enum MediaKind { none, images, video }

class PostModel {
  final String id;
  final String name;
  final String handle;
  final String avatarUrl;
  final String timestamp;
  final DateTime? createdAt;
  final String content;
  final MediaKind mediaKind;
  final List<String> imageUrls;
  final List<double> imageRatios;
  final String? videoHlsUrl;
  final String? videoThumbUrl;
  final double? videoRatio;
  final int? videoDurationS;
  final bool isPinned;
  final int? pinOrder;
  int replyCount;
  int repostCount;
  int likeCount;
  int viewCount;
  bool isLiked;
  bool isReposted;
  bool isBookmarked;

  PostModel({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarUrl,
    required this.timestamp,
    this.createdAt,
    required this.content,
    this.mediaKind = MediaKind.none,
    required this.imageUrls,
    this.imageRatios = const [],
    this.videoHlsUrl,
    this.videoThumbUrl,
    this.videoRatio,
    this.videoDurationS,
    this.isPinned = false,
    this.pinOrder,
    required this.replyCount,
    required this.repostCount,
    required this.likeCount,
    required this.viewCount,
    this.isLiked = false,
    this.isReposted = false,
    this.isBookmarked = false,
  });

  bool get isVideo => mediaKind == MediaKind.video;

  bool get hasMedia => mediaKind != MediaKind.none;

  /// Appwrite `posts` table row.
  factory PostModel.fromAppwrite(Map<String, dynamic> data, {required String id, String? createdAt}) {
    final created = createdAt != null ? DateTime.tryParse(createdAt) : null;
    return PostModel(
      id: id,
      name: data['author_name'] as String? ?? '',
      handle: data['author_handle'] as String? ?? '',
      avatarUrl: data['author_avatar_url'] as String? ?? '',
      timestamp: created != null ? _timeAgo(created) : '',
      createdAt: created,
      content: data['content'] as String? ?? '',
      mediaKind: MediaKind.values.asNameMap()[data['media_kind'] as String?] ?? MediaKind.none,
      imageUrls: (data['image_urls'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      imageRatios: (data['image_ratios'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [],
      videoHlsUrl: data['video_hls_url'] as String?,
      videoThumbUrl: data['video_thumb_url'] as String?,
      videoRatio: (data['video_ratio'] as num?)?.toDouble(),
      videoDurationS: data['video_duration_s'] as int?,
      isPinned: data['is_pinned'] as bool? ?? false,
      pinOrder: data['pin_order'] as int?,
      replyCount: data['reply_count'] as int? ?? 0,
      repostCount: data['repost_count'] as int? ?? 0,
      likeCount: data['like_count'] as int? ?? 0,
      viewCount: data['view_count'] as int? ?? 0,
    );
  }

  /// Legacy mock shape (XPostJson).
  factory PostModel.fromJson(Map<String, dynamic> json) {
    final imageUrls = (json['imageUrls'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
    return PostModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      handle: json['handle'] ?? '',
      avatarUrl: json['avatarUrl'] ?? '',
      timestamp: json['timestamp'] ?? '',
      content: json['content'] ?? '',
      mediaKind: imageUrls.isEmpty ? MediaKind.none : MediaKind.images,
      imageUrls: imageUrls,
      imageRatios: (json['imageRatios'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [],
      replyCount: json['replyCount'] ?? 0,
      repostCount: json['repostCount'] ?? 0,
      likeCount: json['likeCount'] ?? 0,
      viewCount: json['viewCount'] ?? 0,
      isLiked: json['isLiked'] ?? false,
      isReposted: json['isReposted'] ?? false,
      isBookmarked: json['isBookmarked'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'handle': handle,
      'avatarUrl': avatarUrl,
      'timestamp': timestamp,
      'content': content,
      'mediaKind': mediaKind.name,
      'imageUrls': imageUrls,
      'imageRatios': imageRatios,
      'videoHlsUrl': videoHlsUrl,
      'videoThumbUrl': videoThumbUrl,
      'videoRatio': videoRatio,
      'videoDurationS': videoDurationS,
      'isPinned': isPinned,
      'pinOrder': pinOrder,
      'replyCount': replyCount,
      'repostCount': repostCount,
      'likeCount': likeCount,
      'viewCount': viewCount,
      'isLiked': isLiked,
      'isReposted': isReposted,
      'isBookmarked': isBookmarked,
    };
  }

  static String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date.toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    if (diff.inDays < 365) return '${(diff.inDays / 7).floor()}w';
    return '${(diff.inDays / 365).floor()}y';
  }
}
