part of 'blog_bloc.dart';

enum BlogsStatus { initial, loading, success, failure }

class BlogState {
  const BlogState({
    this.status = BlogsStatus.initial,
    this.posts = const [],
    this.nextCursor,
    this.message,
    this.loadingMore = false,
  });

  final BlogsStatus status;
  final List<PublicBlog> posts;
  final String? nextCursor;
  final String? message;
  final bool loadingMore;

  static const _unset = Object();

  BlogState copyWith({
    BlogsStatus? status,
    List<PublicBlog>? posts,
    Object? nextCursor = _unset,
    Object? message = _unset,
    bool? loadingMore,
  }) {
    return BlogState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      nextCursor: identical(nextCursor, _unset) ? this.nextCursor : nextCursor as String?,
      message: identical(message, _unset) ? this.message : message as String?,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}
