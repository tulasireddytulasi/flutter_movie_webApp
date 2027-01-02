part of 'posts_bloc.dart';

sealed class PostsEvent {
  const PostsEvent();
}

/// Initial feed load (also used as the retry / refresh).
final class PostsStarted extends PostsEvent {
  const PostsStarted();
}

/// Fetch the next unpinned page using the stored cursor.
final class PostsLoadMoreRequested extends PostsEvent {
  const PostsLoadMoreRequested();
}

final class PostLikeToggled extends PostsEvent {
  const PostLikeToggled(this.postId);

  final String postId;
}

final class PostRepostToggled extends PostsEvent {
  const PostRepostToggled(this.postId);

  final String postId;
}

final class PostBookmarkToggled extends PostsEvent {
  const PostBookmarkToggled(this.postId);

  final String postId;
}

/// A post became visible in the feed.
final class PostViewed extends PostsEvent {
  const PostViewed(this.postId);

  final String postId;
}
