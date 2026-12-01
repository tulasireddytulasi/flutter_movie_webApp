import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/providers/blog_provider.dart';
import 'package:provider/provider.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blod_card.dart';

class BlogsScreen extends StatefulWidget {
  const BlogsScreen({super.key});

  @override
  State<BlogsScreen> createState() => _BlogsScreenState();
}

class _BlogsScreenState extends State<BlogsScreen> {
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktopOrTablet = screenWidth >= 600;
    return ChangeNotifierProvider(
      create: (_) => BlogProvider()..fetchBlogs(),
      child: Consumer<BlogProvider>(
        builder: (context, provider, child) =>
            _buildScreen(context, provider, isDesktopOrTablet),
      ),
    );
  }

  Widget _buildScreen(
    BuildContext context,
    BlogProvider provider,
    bool isDesktopOrTablet,
  ) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/blogs/create'),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Write a story'),
      ),
      appBar: !isDesktopOrTablet
          ? AppBar(
              title: Text(
                "Marvel Blogs",
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
            )
          : null,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (provider.status == BlogStatus.initial ||
                    provider.status == BlogStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.status != BlogStatus.success) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            provider.status == BlogStatus.noNetwork
                                ? Icons.wifi_off
                                : provider.status == BlogStatus.empty
                                ? Icons.article_outlined
                                : Icons.error_outline,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            provider.message ?? 'No blogs available yet.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: provider.fetchBlogs,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final columnCount = constraints.maxWidth >= 900
                    ? 3
                    : constraints.maxWidth >= 600
                    ? 2
                    : 1;
                return MasonryGridView.count(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 110),
                  crossAxisCount: columnCount,
                  itemCount: provider.blogs.length,
                  itemBuilder: (context, index) {
                    final blogInfo = provider.blogs[index];
                    return InkWell(
                      onTap: () {
                        context.push(
                          '/blog/${buildSeoSlug(blogInfo.id, blogInfo.title)}',
                          extra: const {
                            detailPresentationExtra: detailPresentationModal,
                          },
                        );
                      },
                      child: BlogCard(
                        blogTitle: blogInfo.title,
                        blogPoster: blogInfo.poster,
                        blogCreateDate: blogInfo.createDate,
                        blogReadTime: blogInfo.readTime,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
