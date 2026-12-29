import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/routing/detail_navigation.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_block_parser.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_preview.dart';
import 'package:moviewebapp/app/views/md_editor/md_open_browser_tab.dart'
    if (dart.library.js_interop) 'package:moviewebapp/app/views/md_editor/md_open_browser_tab_web.dart';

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

  void _openLink(String destination) {
    final uri = Uri.tryParse(destination);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only valid HTTP and HTTPS links can be opened.'),
        ),
      );
      return;
    }
    if (!openBrowserTab(uri.toString())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opening links is only supported in a browser.'),
        ),
      );
    }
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
        return MarkdownPreview(
          document: document,
          onLinkTap: _openLink,
          header: _ArticleHeader(post: article.post),
        );
      },
    ),
  );
}

class _ArticleHeader extends StatelessWidget {
  const _ArticleHeader({required this.post});

  final PublicBlog post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(
      context,
    ).formatMediumDate(post.publishedAt.toLocal());
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.category.isNotEmpty)
            Text(post.category, style: theme.textTheme.labelLarge),
          Text(post.title, style: theme.textTheme.headlineMedium),
          if (post.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(post.summary, style: theme.textTheme.bodyLarge),
          ],
          const SizedBox(height: 12),
          Text(
            [
              if (post.authorName.isNotEmpty) 'By ${post.authorName}',
              if (post.readingTimeMinutes != null)
                '${post.readingTimeMinutes} min read',
              date,
            ].join('  •  '),
            style: theme.textTheme.bodySmall,
          ),
          if (post.coverUrl.isNotEmpty) ...[
            const SizedBox(height: 20),
            MarkdownNetworkImage(
              source: post.coverUrl,
              alt: post.title,
              cover: true,
            ),
          ],
        ],
      ),
    );
  }
}
