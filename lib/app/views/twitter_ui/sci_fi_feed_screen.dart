import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
import 'package:moviewebapp/app/views/twitter_ui/widgets/feed_retention.dart';
import 'package:moviewebapp/app/views/twitter_ui/widgets/transmission_card.dart';

final List<PostModel> _posts = XPostJson.marvelMovies.map((item) => PostModel.fromJson(item)).toList();

/// Sci-fi minimal take on the movie feed: posts rendered as numbered
/// "transmission log" entries in a single editorial column.
class SciFiFeedScreen extends StatefulWidget {
  const SciFiFeedScreen({super.key, this.posts});

  final List<PostModel>? posts;

  @override
  State<SciFiFeedScreen> createState() => _SciFiFeedScreenState();
}

class _SciFiFeedScreenState extends State<SciFiFeedScreen> with AutomaticKeepAliveClientMixin {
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
    final posts = widget.posts ?? _posts;
    _scheduleMeasurement();
    return Scaffold(
      backgroundColor: Colors.transparent,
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
              child: ListView.builder(
                key: const PageStorageKey<String>('memory-feed'),
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 32),
                scrollCacheExtent: ScrollCacheExtent.pixels(
                  MediaQuery.sizeOf(context).height.clamp(350.0, 900.0).toDouble(),
                ),
                itemCount: posts.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: ManifestHeader(
                        title: 'MEMORY FEED',
                        loadedCount: posts.length,
                        countLabel: 'MEMORIES IMPLANTED',
                      ),
                    );
                  }
                  final post = posts[index - 1];
                  return RetainedFeedItem(
                    key: ValueKey(post.id),
                    index: index - 1,
                    retention: _retention,
                    child: TransmissionCard(post: post, index: index - 1),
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
