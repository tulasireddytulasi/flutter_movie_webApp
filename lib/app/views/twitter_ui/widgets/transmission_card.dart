import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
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
    final desaturated =
        context.select<DesaturationProvider, bool>((p) => p.enabled);
    final active = !desaturated;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LogIndex(index: index, timestamp: post.timestamp, active: active),
        const SizedBox(height: 12),
        if (post.imageUrls.isNotEmpty) ...[
          _FrameStrip(
            postId: post.id,
            imageUrls: post.imageUrls,
            imageRatios: post.imageRatios,
            active: active,
            desaturated: desaturated,
            onTapFrame: (i) => _openPreview(context, i),
          ),
          const SizedBox(height: 14),
        ],
        _TransmissionBody(post: post, active: active),
        const SizedBox(height: 14),
        FooterWidget(
          post: post,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: active ? 0.9 : 0.35),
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
          child: Divider(
            height: 1,
            thickness: 1,
            color: color.withValues(alpha: active ? 0.8 : 0.3),
          ),
        ),
      ],
    );
  }
}

/// Letterboxed images presented as "frames" from the transmission.
class _FrameStrip extends StatelessWidget {
  const _FrameStrip({
    required this.postId,
    required this.imageUrls,
    required this.imageRatios,
    required this.active,
    required this.desaturated,
    required this.onTapFrame,
  });

  final String postId;
  final List<String> imageUrls;
  final List<double> imageRatios;
  final bool active;
  final bool desaturated;
  final ValueChanged<int> onTapFrame;

  static const double _stripHeight = 340;
  static const double _fallbackRatio = 4 / 3;

  double _ratioAt(int index) =>
      index < imageRatios.length ? imageRatios[index] : _fallbackRatio;

  @override
  Widget build(BuildContext context) {
    if (imageUrls.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 480),
          child: _Frame(
            url: imageUrls.first,
            aspectRatio: _ratioAt(0),
            active: active,
            desaturated: desaturated,
            memCacheWidth: 760,
            onTap: () => onTapFrame(0),
          ),
        ),
      );
    }
    return SizedBox(
      height: _stripHeight,
      child: ListView.separated(
        key: PageStorageKey<String>('memory-feed-gallery-$postId'),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: imageUrls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) => _Frame(
          key: ValueKey(imageUrls[index]),
          url: imageUrls[index],
          aspectRatio: _ratioAt(index),
          active: active,
          desaturated: desaturated,
          memCacheWidth: 600,
          onTap: () => onTapFrame(index),
        ),
      ),
    );
  }
}

/// A frame sized to the image's stored aspect ratio so the photo is
/// never cropped and the layout is known before the image loads.
class _Frame extends StatelessWidget {
  const _Frame({
    super.key,
    required this.url,
    required this.aspectRatio,
    required this.active,
    required this.desaturated,
    required this.memCacheWidth,
    required this.onTap,
  });

  final String url;
  final double aspectRatio;
  final bool active;
  final bool desaturated;
  final int memCacheWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: RepaintBoundary(
          child: DesaturatingFrame(
            desaturated: desaturated,
            active: active,
            aspectRatio: aspectRatio,
            child: CachedNetworkImage(
              // Ask Cloudflare for a small file; memCacheWidth alone is
              // ignored by the web image loader.
              imageUrl: R2Config.sizedImageUrl(url, width: memCacheWidth),
              fit: BoxFit.cover,
              memCacheWidth: memCacheWidth,
              fadeInDuration: Duration.zero,
              fadeOutDuration: Duration.zero,
              filterQuality: FilterQuality.low,
              placeholder: (_, __) => Container(color: Theme.of(context).colorScheme.surfaceContainerHighest),
              errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white24),
            ),
          ),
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
