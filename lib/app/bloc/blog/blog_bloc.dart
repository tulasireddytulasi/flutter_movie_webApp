import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:moviewebapp/app/views/blogs_screen/public_blog_repository.dart';

part 'blog_event.dart';
part 'blog_state.dart';

/// Public blog archive list. Loads pages from [PublicBlogRepository] and
/// keeps the next cursor for manual "load more" pagination.
class BlogBloc extends Bloc<BlogEvent, BlogState> {
  BlogBloc({PublicBlogRepository? repository})
    : _repository = repository ?? HttpPublicBlogRepository(),
      _ownsRepository = repository == null,
      super(const BlogState()) {
    on<BlogsStarted>(_onStarted);
    on<BlogsLoadMoreRequested>(_onLoadMore);
  }

  final PublicBlogRepository _repository;
  final bool _ownsRepository;

  Future<void> _onStarted(BlogsStarted event, Emitter<BlogState> emit) async {
    emit(state.copyWith(status: BlogsStatus.loading, message: null));
    try {
      final page = await _repository.list();
      emit(state.copyWith(
        status: BlogsStatus.success,
        posts: page.posts,
        nextCursor: page.nextCursor,
      ));
    } catch (error) {
      emit(state.copyWith(status: BlogsStatus.failure, message: error.toString()));
    }
  }

  Future<void> _onLoadMore(BlogsLoadMoreRequested event, Emitter<BlogState> emit) async {
    if (state.status == BlogsStatus.loading || state.loadingMore || state.nextCursor == null) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final page = await _repository.list(cursor: state.nextCursor);
      emit(state.copyWith(
        posts: [...state.posts, ...page.posts],
        nextCursor: page.nextCursor,
        loadingMore: false,
      ));
    } catch (error) {
      emit(state.copyWith(loadingMore: false, message: error.toString()));
    }
  }

  @override
  Future<void> close() {
    if (_ownsRepository && _repository is HttpPublicBlogRepository) {
      _repository.close();
    }
    return super.close();
  }
}
