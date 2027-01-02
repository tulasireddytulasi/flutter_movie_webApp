part of 'blog_bloc.dart';

sealed class BlogEvent {
  const BlogEvent();
}

/// Initial load (also used as the retry from the status readout).
final class BlogsStarted extends BlogEvent {
  const BlogsStarted();
}

/// Fetch the next page using the stored cursor.
final class BlogsLoadMoreRequested extends BlogEvent {
  const BlogsLoadMoreRequested();
}
