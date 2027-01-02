import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/bloc/blog/blog_bloc.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
import 'package:moviewebapp/app/views/blogs_screen/public_blog_repository.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/archive_file_card.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/archive_status.dart';

/// Sci-fi "data archive": blogs as numbered case files in a uniform grid,
/// backed by [PublicBlogRepository] via [BlogBloc].
class BlogsScreen2 extends StatelessWidget {
  const BlogsScreen2({super.key, this.repository});

  final PublicBlogRepository? repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BlogBloc(repository: repository)..add(const BlogsStarted()),
      child: const _BlogsArchiveView(),
    );
  }
}

class _BlogsArchiveView extends StatelessWidget {
  const _BlogsArchiveView();

  static const double _hPadding = 24;
  static const double _spacing = 28;
  static const double _textBlockHeight = 150;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Open Markdown editor',
        onPressed: () => context.push('/markdown-editor'),
        child: const Icon(Icons.edit_note),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: BlocBuilder<BlogBloc, BlogState>(
              builder: (context, state) => _buildBody(context, state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, BlogState state) {
    if (state.status == BlogsStatus.initial || state.status == BlogsStatus.loading) {
      return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 1.5)));
    }
    if (state.status == BlogsStatus.failure) {
      return ArchiveStatus(
        code: 'TRANSMISSION ERROR',
        message: state.message,
        onRetry: () => context.read<BlogBloc>().add(const BlogsStarted()),
      );
    }
    if (state.posts.isEmpty) {
      return ArchiveStatus(
        code: 'ARCHIVE EMPTY',
        message: state.message,
        onRetry: () => context.read<BlogBloc>().add(const BlogsStarted()),
      );
    }

    final desaturated = context.select<SettingsBloc, bool>((b) => b.state.monochrome);
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 600
            ? 2
            : 1;
        final itemWidth = (constraints.maxWidth - _hPadding * 2 - _spacing * (columns - 1)) / columns;
        final itemExtent = itemWidth * 9 / 16 + _textBlockHeight * textScale;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(_hPadding, 24, _hPadding, 0),
              sliver: SliverToBoxAdapter(
                child: ManifestHeader(
                  title: 'DATA ARCHIVE',
                  loadedCount: state.posts.length,
                  countLabel: 'FILES DECLASSIFIED',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(_hPadding, 8, _hPadding, 0),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: _spacing,
                  mainAxisSpacing: _spacing + 8,
                  mainAxisExtent: itemExtent,
                ),
                itemCount: state.posts.length,
                itemBuilder: (context, index) {
                  final post = state.posts[index];
                  return ArchiveFileCard(
                    index: index,
                    title: post.title,
                    poster: post.coverUrl,
                    createDate: _archiveDate(post.publishedAt),
                    readTime: post.readingTimeMinutes != null ? '${post.readingTimeMinutes} min read' : '',
                    desaturated: desaturated,
                    onTap: () => context.push(
                      '/blog/${Uri.encodeComponent(post.slug)}',
                      extra: const {detailPresentationExtra: detailPresentationModal},
                    ),
                  );
                },
              ),
            ),
            if (state.nextCursor != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 8),
                  child: Center(child: _LoadMore(loading: state.loadingMore)),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        );
      },
    );
  }

  static String _archiveDate(DateTime date) {
    final d = date.toLocal();
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${d.year}/$mm/$dd';
  }
}

/// Monospace "load more files" cue matching the archive language.
class _LoadMore extends StatelessWidget {
  const _LoadMore({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (loading) {
      return const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 1.5));
    }
    return InkWell(
      onTap: () => context.read<BlogBloc>().add(const BlogsLoadMoreRequested()),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(border: Border.all(color: scheme.onSurface.withValues(alpha: 0.4))),
        child: Text(
          'LOAD MORE FILES ▷',
          style: TextStyle(fontFamily: 'monospace', fontSize: 11, letterSpacing: 2, color: scheme.onSurface),
        ),
      ),
    );
  }
}
