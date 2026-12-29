import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';

import 'public_blog_repository.dart';

class BlogsScreen2 extends StatefulWidget {
  const BlogsScreen2({super.key, this.repository});

  final PublicBlogRepository? repository;

  @override
  State<BlogsScreen2> createState() => _BlogsScreen2State();
}

class _BlogsScreen2State extends State<BlogsScreen2> {
  late final HttpPublicBlogRepository? _ownedRepository;
  late final PublicBlogRepository _repository;
  final List<PublicBlog> _posts = [];
  String? _nextCursor;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _ownedRepository = widget.repository == null
        ? HttpPublicBlogRepository()
        : null;
    _repository = widget.repository ?? _ownedRepository!;
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _repository.list(cursor: reset ? null : _nextCursor);
      if (!mounted) return;
      setState(() {
        if (reset) _posts.clear();
        _posts.addAll(page.posts);
        _nextCursor = page.nextCursor;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ownedRepository?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton(
      tooltip: 'Open Markdown editor',
      onPressed: () => context.push('/markdown-editor'),
      child: const Icon(Icons.edit_note),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 600
                  ? 2
                  : 1;
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'DATA ARCHIVE',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                  ),
                  if (_posts.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 24,
                          mainAxisSpacing: 24,
                          mainAxisExtent: 180 + 180 * textScale,
                        ),
                        itemCount: _posts.length,
                        itemBuilder: (context, index) {
                          final post = _posts[index];
                          return _BlogCard(
                            post: post,
                            onTap: () => context.push(
                              '/blog/${Uri.encodeComponent(post.slug)}',
                              extra: const {
                                detailPresentationExtra:
                                    detailPresentationModal,
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
                      child: Center(
                        child: _loading
                            ? const CircularProgressIndicator()
                            : _error != null
                            ? Column(
                                children: [
                                  Text('Could not load blogs: $_error'),
                                  TextButton(
                                    onPressed: () =>
                                        _load(reset: _posts.isEmpty),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              )
                            : _posts.isEmpty
                            ? const Text('No published blogs yet.')
                            : _nextCursor != null
                            ? TextButton(
                                onPressed: _load,
                                child: const Text('Load more'),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _BlogCard extends StatelessWidget {
  const _BlogCard({required this.post, required this.onTap});

  final PublicBlog post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 180,
              child: post.coverUrl.isEmpty
                  ? const ColoredBox(
                      color: Colors.black12,
                      child: Icon(Icons.article_outlined, size: 48),
                    )
                  : Image.network(
                      post.coverUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        post.summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(post.publishedAt.toLocal()),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
