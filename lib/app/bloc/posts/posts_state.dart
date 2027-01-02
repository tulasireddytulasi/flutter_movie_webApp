part of 'posts_bloc.dart';

enum PostsStatus { initial, loading, success, failure }

class PostsState {
  const PostsState({
    this.status = PostsStatus.initial,
    this.posts = const [],
    this.nextCursor,
    this.message,
    this.loadingMore = false,
  });

  final PostsStatus status;
  final List<PostModel> posts;
  final String? nextCursor;
  final String? message;
  final bool loadingMore;

  static const _unset = Object();

  PostsState copyWith({
    PostsStatus? status,
    List<PostModel>? posts,
    Object? nextCursor = _unset,
    Object? message = _unset,
    bool? loadingMore,
  }) {
    return PostsState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      nextCursor: identical(nextCursor, _unset) ? this.nextCursor : nextCursor as String?,
      message: identical(message, _unset) ? this.message : message as String?,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}
