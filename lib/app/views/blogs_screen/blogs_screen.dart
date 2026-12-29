import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/providers/blog_provider.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/archive_file_card.dart';
import 'package:provider/provider.dart';

/// Sci-fi "data archive": blogs as numbered case files in a uniform grid.
class BlogsScreen extends StatelessWidget {
  const BlogsScreen({super.key});

  static const double _hPadding = 24;
  static const double _spacing = 28;
  static const double _textBlockHeight = 150;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => BlogProvider()..fetchBlogs(),
      child: Scaffold(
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
              child: Consumer<BlogProvider>(
                builder: (context, provider, _) => _buildBody(context, provider),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, BlogProvider provider) {
    if (provider.status == BlogStatus.initial || provider.status == BlogStatus.loading) {
      return const Center(
        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 1.5)),
      );
    }
    if (provider.status != BlogStatus.success) return _ArchiveStatus(provider: provider);

    final desaturated = context.select<DesaturationProvider, bool>((p) => p.enabled);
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
                  loadedCount: provider.blogs.length,
                  countLabel: 'FILES DECLASSIFIED',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(_hPadding, 8, _hPadding, 110),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: _spacing,
                  mainAxisSpacing: _spacing + 8,
                  mainAxisExtent: itemExtent,
                ),
                itemCount: provider.blogs.length,
                itemBuilder: (context, index) {
                  final blog = provider.blogs[index];
                  return ArchiveFileCard(
                    index: index,
                    title: blog.title,
                    poster: blog.poster,
                    createDate: blog.createDate,
                    readTime: blog.readTime,
                    desaturated: desaturated,
                    onTap: () => context.push(
                      '/blog/${buildSeoSlug(blog.id, blog.title)}',
                      extra: const {detailPresentationExtra: detailPresentationModal},
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Monospace empty / offline / error readout with a retry cue.
class _ArchiveStatus extends StatelessWidget {
  const _ArchiveStatus({required this.provider});

  final BlogProvider provider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final code = switch (provider.status) {
      BlogStatus.noNetwork => 'NO SIGNAL',
      BlogStatus.empty => 'ARCHIVE EMPTY',
      _ => 'TRANSMISSION ERROR',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              code,
              style: TextStyle(fontFamily: 'monospace', fontSize: 13, letterSpacing: 4, color: scheme.onSurface),
            ),
            const SizedBox(height: 10),
            Text(
              provider.message ?? 'No blogs available yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                letterSpacing: 1,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: provider.fetchBlogs,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(border: Border.all(color: scheme.onSurface.withValues(alpha: 0.4))),
                child: Text(
                  'RETRY ▷',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 11, letterSpacing: 2, color: scheme.onSurface),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
