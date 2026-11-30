import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/views/blogs_screen/dummy_data.dart';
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
    return Scaffold(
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
                final columnCount = constraints.maxWidth >= 900
                    ? 3
                    : constraints.maxWidth >= 600
                    ? 2
                    : 1;
                return MasonryGridView.count(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 110),
                  crossAxisCount: columnCount,
                  itemCount: DummyData.blogsData.length,
                  itemBuilder: (context, index) {
                    final blogInfo = DummyData.blogsData[index];
                    return InkWell(
                      onTap: () {
                        context.push(
                          '/blog/${buildSeoSlug('${index + 1}', blogInfo["blogTitle"])}',
                          extra: const {
                            detailPresentationExtra: detailPresentationModal,
                          },
                        );
                      },
                      child: BlogCard(
                        blogTitle: blogInfo["blogTitle"],
                        blogPoster: blogInfo["blogPoster"],
                        blogCreateDate: blogInfo["blogCreateDate"],
                        blogReadTime: blogInfo["blogReadTime"],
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
