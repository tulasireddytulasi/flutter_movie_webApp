import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Viewport-centered retention for heavy feed cards. Tracks which item sits
/// nearest the scroll-viewport center and keeps only the [radius]-window of
/// items around it alive — smooth scrolling with bounded memory.
class FeedRetentionController {
  FeedRetentionController({required this.onRegistered});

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

/// Wraps one feed card: registers it with a [FeedRetentionController] and
/// reports `wantKeepAlive` only while inside the retention window.
class RetainedFeedItem extends StatefulWidget {
  const RetainedFeedItem({super.key, required this.index, required this.retention, required this.child});

  final int index;
  final FeedRetentionController retention;
  final Widget child;

  @override
  State<RetainedFeedItem> createState() => _RetainedFeedItemState();
}

class _RetainedFeedItemState extends State<RetainedFeedItem> with AutomaticKeepAliveClientMixin {
  late final ValueNotifier<bool> _retained;

  @override
  void initState() {
    _retained = ValueNotifier(widget.retention.contains(widget.index));
    super.initState();
    _retained.addListener(updateKeepAlive);
    widget.retention.register(widget.index, context, _retained);
  }

  @override
  void didUpdateWidget(covariant RetainedFeedItem oldWidget) {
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
