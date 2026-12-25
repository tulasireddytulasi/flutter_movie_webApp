import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Horizontal strip of square thumbnails. The selected thumbnail has a white
/// border and is always scrolled to the horizontal center of the strip.
class PreviewThumbnailStrip extends StatefulWidget {
  const PreviewThumbnailStrip({
    super.key,
    required this.imageUrls,
    required this.selectedIndex,
    required this.onSelected,
    this.selectedBorderColor = Colors.white,
    this.thumbnailWidth,
    this.thumbnailAspectRatio = 1,
    this.centerSelected = true,
  });

  final List<String> imageUrls;
  final ValueListenable<int> selectedIndex;
  final ValueChanged<int> onSelected;
  final Color selectedBorderColor;
  final double? thumbnailWidth;
  final double thumbnailAspectRatio;
  final bool centerSelected;

  @override
  State<PreviewThumbnailStrip> createState() => _PreviewThumbnailStripState();
}

class _PreviewThumbnailStripState extends State<PreviewThumbnailStrip> {
  static const double _gap = 4.0;

  final ScrollController _scrollController = ScrollController();
  bool _userScrolling = false;
  double? _lastExtent;

  double get _thumbSize => widget.thumbnailWidth ?? (MediaQuery.sizeOf(context).shortestSide < 600 ? 44.0 : 42.0);

  double get _itemExtent => _thumbSize + _gap;

  double get _centerOffset => widget.centerSelected ? 0 : (_scrollController.position.viewportDimension - _itemExtent) / 2;

  double _offsetFor(int index) => (index * _itemExtent - _centerOffset)
      .clamp(0.0, _scrollController.position.maxScrollExtent).toDouble();

  @override
  void initState() {
    super.initState();
    widget.selectedIndex.addListener(_onSelectedChanged);
  }

  @override
  void didUpdateWidget(covariant PreviewThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      oldWidget.selectedIndex.removeListener(_onSelectedChanged);
      widget.selectedIndex.addListener(_onSelectedChanged);
    }
  }

  @override
  void dispose() {
    widget.selectedIndex.removeListener(_onSelectedChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSelectedChanged() {
    if (_userScrolling || !_scrollController.hasClients) return;
    _scrollController.animateTo(
      _offsetFor(widget.selectedIndex.value),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  // Snap to the thumbnail nearest the center once the user stops scrolling.
  bool _onScrollNotification(UserScrollNotification notification) {
    if (notification.direction != ScrollDirection.idle) {
      _userScrolling = true;
      return false;
    }
    if (!_userScrolling) return false;
    _userScrolling = false;
    if (widget.imageUrls.isEmpty) return false;
    final index = ((_scrollController.offset + _centerOffset) / _itemExtent).round().clamp(0, widget.imageUrls.length - 1);
    _scrollController.animateTo(
      _offsetFor(index),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
    if (index != widget.selectedIndex.value) widget.onSelected(index);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final thumbSize = _thumbSize;

    // Re-center after the first layout and whenever the thumbnail size changes (e.g. rotation).
    if (_lastExtent != _itemExtent) {
      _lastExtent = _itemExtent;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(_offsetFor(widget.selectedIndex.value));
        }
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final sidePadding = widget.centerSelected ? ((constraints.maxWidth - thumbSize) / 2).clamp(0.0, double.infinity) : 0.0;
        final list = NotificationListener<UserScrollNotification>(
          onNotification: _onScrollNotification,
          child: ValueListenableBuilder<int>(
            valueListenable: widget.selectedIndex,
            builder: (context, selected, _) => ListView.builder(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: sidePadding),
              itemExtent: _itemExtent,
              itemCount: widget.imageUrls.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gap / 2),
                child: _Thumbnail(
                  url: widget.imageUrls[index],
                  selected: index == selected,
                  selectedBorderColor: widget.selectedBorderColor,
                  onTap: () => widget.onSelected(index),
                ),
              ),
            ),
          ),
        );
        return SizedBox(
          height: thumbSize / widget.thumbnailAspectRatio,
          child: widget.centerSelected ? ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
              stops: [0.0, 0.15, 0.85, 1.0],
            ).createShader(rect),
            child: list,
          ) : list,
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url, required this.selected, required this.onTap, required this.selectedBorderColor});

  final String url;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedBorderColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: selected ? 1.0 : 0.7,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: selected ? selectedBorderColor : Colors.transparent, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (context, _) => const ColoredBox(color: Color(0xFF2F3336)),
              errorWidget: (context, _, __) => const ColoredBox(color: Color(0xFF2F3336)),
            ),
          ),
        ),
      ),
    );
  }
}
