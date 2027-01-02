import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/widgets/desaturating_frame.dart';

/// Sci-fi "case file" entry for the blogs archive: a monospace index line,
/// a 16:9 poster frame, a clamped title, and an `ACCESS FILE ▷` cue.
/// Fills the height it is given so grid rows stay aligned.
class ArchiveFileCard extends StatefulWidget {
  const ArchiveFileCard({
    super.key,
    required this.index,
    required this.title,
    required this.poster,
    required this.createDate,
    required this.readTime,
    required this.desaturated,
    required this.onTap,
  });

  final int index;
  final String title;
  final String poster;
  final String createDate;
  final String readTime;
  final bool desaturated;
  final VoidCallback onTap;

  @override
  State<ArchiveFileCard> createState() => _ArchiveFileCardState();
}

class _ArchiveFileCardState extends State<ArchiveFileCard> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  static const _mono = 'monospace';

  String get _date => widget.createDate.replaceAll('/', '.');

  String get _readTime => widget.readTime.replaceAll(RegExp(r'\s*read', caseSensitive: false), '').toUpperCase();

  Widget _poster(ColorScheme scheme) {
    if (widget.poster.isEmpty) return _placeholder(scheme);
    if (widget.poster.startsWith('http')) {
      return Image.network(
        widget.poster,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
        errorBuilder: (context, error, stack) => _placeholder(scheme),
      );
    }
    return Image.asset(widget.poster, fit: BoxFit.cover, filterQuality: FilterQuality.low);
  }

  Widget _placeholder(ColorScheme scheme) => ColoredBox(
    color: scheme.onSurface.withValues(alpha: 0.06),
    child: Center(child: Icon(Icons.article_outlined, size: 40, color: scheme.onSurface.withValues(alpha: 0.3))),
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _hovered,
    builder: (context, hovered, child) => _buildCard(context, hovered),
  );

  Widget _buildCard(BuildContext context, bool hovered) {
    final scheme = Theme.of(context).colorScheme;
    final meta = scheme.onSurface.withValues(alpha: 0.4);
    final accent = hovered ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'FILE ${(widget.index + 1).toString().padLeft(3, '0')}',
                  style: TextStyle(
                    fontFamily: _mono,
                    fontSize: 11,
                    letterSpacing: 2,
                    color: hovered ? scheme.primary : scheme.onSurface,
                  ),
                ),
                if (_date.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Text(
                    _date,
                    style: TextStyle(fontFamily: _mono, fontSize: 11, letterSpacing: 2, color: meta),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(child: Divider(height: 1, thickness: 1, color: scheme.onSurface.withValues(alpha: 0.15))),
                if (_readTime.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Text(
                    _readTime,
                    style: TextStyle(fontFamily: _mono, fontSize: 10, letterSpacing: 2, color: meta),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            RepaintBoundary(
              child: DesaturatingFrame(
                desaturated: widget.desaturated,
                active: hovered,
                activeBorderColor: scheme.primary,
                aspectRatio: 16 / 9,
                child: _poster(scheme),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Text(
                widget.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.3,
                  color: scheme.onSurface.withValues(alpha: 0.92),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'ACCESS FILE ▷',
              style: TextStyle(fontFamily: _mono, fontSize: 10, letterSpacing: 2.5, color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
