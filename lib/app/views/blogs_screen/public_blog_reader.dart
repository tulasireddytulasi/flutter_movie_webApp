import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/routing/detail_navigation.dart';
import 'package:moviewebapp/app/theme/app_theme.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_block_parser.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_details.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_preview.dart';

import 'public_blog_repository.dart';

class PublicBlogReader extends StatefulWidget {
  const PublicBlogReader({super.key, required this.slug, this.repository});

  final String slug;
  final PublicBlogRepository? repository;

  @override
  State<PublicBlogReader> createState() => _PublicBlogReaderState();
}

class _PublicBlogReaderState extends State<PublicBlogReader> {
  late final HttpPublicBlogRepository? _ownedRepository;
  late final PublicBlogRepository _repository;
  late Future<(PublicBlogArticle, MarkdownDocument)> _article;
  bool _themeInverted = false;

  @override
  void initState() {
    super.initState();
    _ownedRepository = widget.repository == null
        ? HttpPublicBlogRepository()
        : null;
    _repository = widget.repository ?? _ownedRepository!;
    _article = _load();
  }

  Future<(PublicBlogArticle, MarkdownDocument)> _load() async {
    final article = await _repository.read(widget.slug);
    return (article, const MarkdownBlockParser().parse(article.markdown));
  }

  @override
  void didUpdateWidget(covariant PublicBlogReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) _article = _load();
  }

  @override
  void dispose() {
    _ownedRepository?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Blog'),
      leading: IconButton(
        tooltip: 'Back to blogs',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => handleDetailClose(context, fallbackRoute: '/blogs'),
      ),
    ),
    body: FutureBuilder<(PublicBlogArticle, MarkdownDocument)>(
      future: _article,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is PublicBlogNotFound
                      ? 'Blog not found.'
                      : 'Could not load blog: $error',
                ),
                if (error is! PublicBlogNotFound)
                  TextButton(
                    onPressed: () => setState(() => _article = _load()),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          );
        }
        final (article, document) = snapshot.requireData;
        final post = article.post;
        final appTheme = Theme.of(context);
        final readerTheme = !_themeInverted
            ? appTheme
            : appTheme.brightness == Brightness.dark
            ? AppTheme.getLightTheme()
            : AppTheme.getDarkTheme();
        return MdBlogPreview(
          details: MdBlogDetails(
            category: post.category,
            title: post.title,
            coverUrl: post.coverUrl,
            summary: post.summary,
          ),
          document: document,
          themeInverted: _themeInverted,
          onToggleTheme: () => setState(() => _themeInverted = !_themeInverted),
          theme: readerTheme,
          backgroundColor: readerTheme.scaffoldBackgroundColor,
          byline: _PublishedByline(post: post),
        );
      },
    ),
  );
}

class _PublishedByline extends StatelessWidget {
  const _PublishedByline({required this.post});

  final PublicBlog post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(
      context,
    ).formatMediumDate(post.publishedAt.toLocal());
    final metadata = [
      if (post.readingTimeMinutes != null)
        '${post.readingTimeMinutes} min read',
      date,
    ].join('  \u2022  ');
    return Text.rich(
      TextSpan(
        children: [
          if (post.authorName.trim().isNotEmpty) ...[
            const TextSpan(text: 'By '),
            TextSpan(
              text: post.authorName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const TextSpan(text: '  \u2022  '),
          ],
          TextSpan(text: metadata),
        ],
      ),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
