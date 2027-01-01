import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/views/image_preview_screen/image_preview_screen.dart';

/// The VISUAL RECORD tab of a personnel file: every profile image on record,
/// laid out as indexed frames (FRM·NNN) with hairline borders. Tapping a frame
/// opens the existing fullscreen preview at that index.
class VisualRecordGrid extends StatefulWidget {
  const VisualRecordGrid({super.key, required this.images, required this.actorId, required this.actorName});

  final List<String> images;
  final String actorId;
  final String actorName;

  @override
  State<VisualRecordGrid> createState() => _VisualRecordGridState();
}

class _VisualRecordGridState extends State<VisualRecordGrid> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final width = MediaQuery.of(context).size.width;
    final columns = width < 600 ? 3 : 4;

    if (widget.images.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            'NO FRAMES ON RECORD',
            style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 2, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 3 / 4,
        ),
        itemCount: widget.images.length,
        itemBuilder: (context, index) => _Frame(
          path: widget.images[index],
          index: index,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ImagePreviewScreen(
                  currentIndex: index,
                  actorId: widget.actorId,
                  actorNames: [widget.actorName],
                  actorsImages: widget.images,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Frame extends StatefulWidget {
  const _Frame({required this.path, required this.index, required this.onTap});

  final String path;
  final int index;
  final VoidCallback onTap;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            border: Border.all(
              color: _hovered ? theme.colorScheme.primary : theme.dividerColor,
              width: _hovered ? 1.5 : 1,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                ApiConstants.movieImageBaseUrlw3422 + widget.path,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
              Positioned(
                top: 4,
                left: 6,
                child: Text(
                  'FRM·${(widget.index + 1).toString().padLeft(3, '0')}',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.5,
                    color: Colors.white.withValues(alpha: 0.85),
                    shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
