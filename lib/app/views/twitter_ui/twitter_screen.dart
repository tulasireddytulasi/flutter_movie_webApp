import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/twitter_ui/widgets/feed_retention.dart';
import 'widgets/post_card_widget.dart';

// Assuming jsonString is your raw JSON string data:
final List<PostModel> mockPosts = XPostJson.marvelMovies.map((item) => PostModel.fromJson(item)).toList();

class TwitterFeedScreen extends StatefulWidget {
  const TwitterFeedScreen({super.key});

  @override
  State<TwitterFeedScreen> createState() => _TwitterFeedScreenState();
}

class _TwitterFeedScreenState extends State<TwitterFeedScreen> with AutomaticKeepAliveClientMixin {
  final _viewportKey = GlobalKey();
  final _scrollController = ScrollController();
  late final FeedRetentionController _retention;
  bool _measurementScheduled = false;

  @override
  void initState() {
    super.initState();
    _retention = FeedRetentionController(onRegistered: _scheduleMeasurement);
    _scrollController.addListener(_scheduleMeasurement);
  }

  void _scheduleMeasurement() {
    if (!mounted || _measurementScheduled) return;
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) return;
      final viewport = _viewportKey.currentContext?.findRenderObject();
      if (viewport is RenderBox && viewport.attached && viewport.hasSize) {
        _retention.updateFromViewport(viewport);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scheduleMeasurement);
    _scrollController.dispose();
    _retention.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    _scheduleMeasurement();
    return Scaffold(
      backgroundColor: const Color(0xFF000000), // True Pure Black
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            key: _viewportKey,
            constraints: const BoxConstraints(maxWidth: 760),
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                if (notification.depth == 0) _scheduleMeasurement();
                return false;
              },
              child: ListView.separated(
                key: const PageStorageKey<String>('memory-feed-timeline'),
                controller: _scrollController,
                scrollCacheExtent: ScrollCacheExtent.pixels(
                  MediaQuery.sizeOf(context).height.clamp(350.0, 900.0).toDouble(),
                ),
                itemCount: mockPosts.length,
                separatorBuilder: (context, index) =>
                    const Divider(color: Color(0xFF2F3336), height: 1.0, thickness: 1.0),
                itemBuilder: (context, index) {
                  return RetainedFeedItem(
                    key: ValueKey(mockPosts[index].id),
                    index: index,
                    retention: _retention,
                    child: PostCardWidget(post: mockPosts[index]),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
