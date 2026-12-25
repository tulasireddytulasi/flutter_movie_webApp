import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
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
  late final _FeedRetentionController _retention;
  bool _measurementScheduled = false;

  @override
  void initState() {
    super.initState();
    _retention = _FeedRetentionController(onRegistered: _scheduleMeasurement);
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
                  return _RetainedFeedItem(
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

class _FeedRetentionController {
  _FeedRetentionController({required this.onRegistered});

  static const radius = 5;
  final VoidCallback onRegistered;
  final _entries = <int, ({BuildContext context, ValueNotifier<bool> retained})>{};
  int _center = 0;

  bool contains(int index) => (index - _center).abs() <= radius;

  void register(int index, BuildContext context, ValueNotifier<bool> retained) {
    _entries[index] = (context: context, retained: retained);
    retained.value = contains(index);
    onRegistered();
  }

  void unregister(int index, ValueNotifier<bool> retained) {
    if (identical(_entries[index]?.retained, retained)) _entries.remove(index);
  }

  void updateFromViewport(RenderBox viewport) {
    final center = viewport.size.height / 2;
    var nearest = _center;
    var nearestDistance = double.infinity;
    for (final entry in _entries.entries) {
      if (!entry.value.context.mounted) continue;
      final box = entry.value.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      RenderObject? ancestor = box;
      var offstage = false;
      while (ancestor != null && ancestor != viewport) {
        final data = ancestor.parentData;
        if (data is SliverMultiBoxAdaptorParentData && data.keptAlive) {
          offstage = true;
          break;
        }
        ancestor = ancestor.parent;
      }
      if (offstage || ancestor != viewport) continue;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = top + box.size.height;
      if (bottom <= 0 || top >= viewport.size.height) continue;
      final distance = center < top
          ? top - center
          : center > bottom
          ? center - bottom
          : 0.0;
      if (distance < nearestDistance) {
        nearest = entry.key;
        nearestDistance = distance;
      }
    }
    if (nearest == _center) return;
    _center = nearest;
    for (final entry in _entries.entries.toList(growable: false)) {
      final retain = contains(entry.key);
      if (entry.value.retained.value != retain) entry.value.retained.value = retain;
    }
  }

  void dispose() => _entries.clear();
}

class _RetainedFeedItem extends StatefulWidget {
  const _RetainedFeedItem({super.key, required this.index, required this.retention, required this.child});

  final int index;
  final _FeedRetentionController retention;
  final Widget child;

  @override
  State<_RetainedFeedItem> createState() => _RetainedFeedItemState();
}

class _RetainedFeedItemState extends State<_RetainedFeedItem> with AutomaticKeepAliveClientMixin {
  late final ValueNotifier<bool> _retained;

  @override
  void initState() {
    _retained = ValueNotifier(widget.retention.contains(widget.index));
    super.initState();
    _retained.addListener(updateKeepAlive);
    widget.retention.register(widget.index, context, _retained);
  }

  @override
  void didUpdateWidget(covariant _RetainedFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index || oldWidget.retention != widget.retention) {
      oldWidget.retention.unregister(oldWidget.index, _retained);
      widget.retention.register(widget.index, context, _retained);
    }
  }

  @override
  bool get wantKeepAlive => _retained.value;

  @override
  void dispose() {
    widget.retention.unregister(widget.index, _retained);
    _retained.removeListener(updateKeepAlive);
    _retained.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
