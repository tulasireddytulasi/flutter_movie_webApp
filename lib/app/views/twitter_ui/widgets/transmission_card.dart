import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/widgets/desaturating_frame.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:provider/provider.dart';
import 'package:moviewebapp/app/views/celeb_preview_screen/celeb_preview_screen.dart';

import 'footer_widget.dart';

/// Sci-fi minimal "transmission log" card: a numbered dispatch with
/// letterboxed photos, an uppercase byline, and hairline rules instead of
/// a social-media chrome. Emphasis and desaturation follow the global
/// [DesaturationProvider] switch, not hover.
class TransmissionCard extends StatelessWidget {
  const TransmissionCard({super.key, required this.post, required this.index});

  final PostModel post;
  final int index;

  void _openPreview(BuildContext context, int index) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => ImmersivePostDetailScreen(post: post, initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = !context.watch<DesaturationProvider>().enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LogIndex(index: index, timestamp: post.timestamp, active: active),
        const SizedBox(height: 12),
        if (post.imageUrls.isNotEmpty) ...[
          _FrameStrip(
            imageUrls: post.imageUrls,
            active: active,
            onTapFrame: (i) => _openPreview(context, i),
          ),
          const SizedBox(height: 14),
        ],
        _TransmissionBody(post: post, active: active),
        const SizedBox(height: 14),
        Opacity(
          opacity: active ? 1 : 0.55,
          child: FooterWidget(post: post),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

/// `MEM 042 · 02H AGO ─────────` — numbered memory-bank entry header.
class _LogIndex extends StatelessWidget {
  const _LogIndex({required this.index, required this.timestamp, required this.active});

  final int index;
  final String timestamp;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.4);
    return Row(
      children: [
        Text(
          'MEM ${(index + 1).toString().padLeft(3, '0')}',
          style: TextStyle(fontFamily: 'monospace', fontSize: 11, letterSpacing: 2, color: color),
        ),
        if (timestamp.isNotEmpty) ...[
          const SizedBox(width: 12),
          Text(
            timestamp.toUpperCase(),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              letterSpacing: 2,
              color: scheme.onSurface.withValues(alpha: 0.3),
            ),
          ),
        ],
        const SizedBox(width: 12),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 1,
            color: color.withValues(alpha: active ? 0.8 : 0.3),
          ),
        ),
      ],
    );
  }
}

/// Letterboxed images presented as "frames" from the transmission.
class _FrameStrip extends StatelessWidget {
  const _FrameStrip({required this.imageUrls, required this.active, required this.onTapFrame});

  final List<String> imageUrls;
  final bool active;
  final ValueChanged<int> onTapFrame;

  static const double _stripHeight = 340;

  @override
  Widget build(BuildContext context) {
    if (imageUrls.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 480),
          child: _Frame(url: imageUrls.first, active: active, onTap: () => onTapFrame(0)),
        ),
      );
    }
    return SizedBox(
      height: _stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: imageUrls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) => _Frame(
          key: ValueKey(imageUrls[index]),
          url: imageUrls[index],
          active: active,
          onTap: () => onTapFrame(index),
        ),
      ),
    );
  }
}

/// A frame sized to the image's natural aspect ratio so the photo is
/// never cropped. Ratio is resolved once from the cached image stream.
class _Frame extends StatefulWidget {
  const _Frame({super.key, required this.url, required this.active, required this.onTap});

  final String url;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  /// Resolved aspect ratios shared across instances so a warm rebuild
  /// (e.g. tab switch) skips the async image-dimension probe.
  static final Map<String, double> _ratioCache = {};

  final ValueNotifier<double?> _aspectRatio = ValueNotifier(null);
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    final cached = _ratioCache[widget.url];
    if (cached != null) {
      _aspectRatio.value = cached;
      return;
    }
    _stream = CachedNetworkImageProvider(widget.url).resolve(ImageConfiguration.empty);
    _listener = ImageStreamListener((info, _) {
      if (!mounted || info.image.height == 0) return;
      final ratio = info.image.width / info.image.height;
      _ratioCache[widget.url] = ratio;
      _aspectRatio.value = ratio;
    });
    _stream!.addListener(_listener!);
  }

  @override
  void dispose() {
    if (_listener != null) _stream?.removeListener(_listener!);
    _aspectRatio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: ValueListenableBuilder<double?>(
          valueListenable: _aspectRatio,
          builder: (context, ratio, _) {
            if (ratio == null) {
              return AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(color: Theme.of(context).colorScheme.surfaceContainerHighest),
              );
            }
            return RepaintBoundary(
              child: DesaturatingFrame(
                active: widget.active,
                aspectRatio: ratio,
                child: CachedNetworkImage(
                  imageUrl: widget.url,
                  fit: BoxFit.cover,
                  memCacheWidth: 1024,
                  filterQuality: FilterQuality.medium,
                  placeholder: (_, __) => Container(color: Theme.of(context).colorScheme.surfaceContainerHighest),
                  errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white24),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Byline + caption in editorial (non-social) styling.
class _TransmissionBody extends StatelessWidget {
  const _TransmissionBody({required this.post, required this.active});

  final PostModel post;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          post.name.toUpperCase(),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: active ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          post.handle.toUpperCase(),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 10,
            letterSpacing: 1.5,
            color: scheme.onSurface.withValues(alpha: 0.35),
          ),
        ),
        if (post.content.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            post.content,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              fontWeight: FontWeight.w300,
              color: scheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ],
      ],
    );
  }
}
