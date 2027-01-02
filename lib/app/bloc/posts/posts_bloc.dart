import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:moviewebapp/app/core/responses/appwrite_post_repository.dart';
import 'package:moviewebapp/app/models/post_model.dart';

part 'posts_event.dart';

part 'posts_state.dart';

/// Memory feed: pinned posts followed by cursor-paginated posts, plus
/// viewer interactions (like / repost / bookmark / view) applied locally.
class PostsBloc extends Bloc<PostsEvent, PostsState> {
  PostsBloc({PostRepository? repository})
    : _repository = repository ?? AppwritePostRepository(),
      super(const PostsState()) {
    on<PostsStarted>(_onStarted);
    on<PostsLoadMoreRequested>(_onLoadMore);
    on<PostLikeToggled>(_onLikeToggled);
    on<PostRepostToggled>(_onRepostToggled);
    on<PostBookmarkToggled>(_onBookmarkToggled);
    on<PostViewed>(_onViewed);
  }

  final PostRepository _repository;

  Future<void> _onStarted(PostsStarted event, Emitter<PostsState> emit) async {
    emit(state.copyWith(status: PostsStatus.loading, message: null));
    try {
      final pinned = await _repository.listPinned();
      final page = await _repository.listFeed();
      emit(state.copyWith(status: PostsStatus.success, posts: [...pinned, ...page.posts], nextCursor: page.nextCursor));
    } catch (error) {
      emit(state.copyWith(status: PostsStatus.failure, message: error.toString()));
    }
  }

  Future<void> _onLoadMore(PostsLoadMoreRequested event, Emitter<PostsState> emit) async {
    if (state.status == PostsStatus.loading || state.loadingMore || state.nextCursor == null) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final page = await _repository.listFeed(cursor: state.nextCursor);
      emit(state.copyWith(posts: [...state.posts, ...page.posts], nextCursor: page.nextCursor, loadingMore: false));
    } catch (error) {
      emit(state.copyWith(loadingMore: false, message: error.toString()));
    }
  }

  void _onLikeToggled(PostLikeToggled event, Emitter<PostsState> emit) {
    _mutatePost(emit, event.postId, (post) {
      post.isLiked = !post.isLiked;
      post.likeCount += post.isLiked ? 1 : -1;
    });
  }

  void _onRepostToggled(PostRepostToggled event, Emitter<PostsState> emit) {
    _mutatePost(emit, event.postId, (post) {
      post.isReposted = !post.isReposted;
      post.repostCount += post.isReposted ? 1 : -1;
    });
  }

  void _onBookmarkToggled(PostBookmarkToggled event, Emitter<PostsState> emit) {
    _mutatePost(emit, event.postId, (post) => post.isBookmarked = !post.isBookmarked);
  }

  void _onViewed(PostViewed event, Emitter<PostsState> emit) {
    _mutatePost(emit, event.postId, (post) => post.viewCount += 1);
  }

  void _mutatePost(Emitter<PostsState> emit, String postId, void Function(PostModel) mutate) {
    final index = state.posts.indexWhere((post) => post.id == postId);
    if (index < 0) return;
    mutate(state.posts[index]);
    emit(state.copyWith(posts: [...state.posts]));
  }
}
