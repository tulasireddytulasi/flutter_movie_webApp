import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';

/// Sci-fi minimal "manifest" card: monochrome portrait that colorizes on
/// hover, an index number, and hairline typography.
class ActorManifestCard extends StatefulWidget {
  const ActorManifestCard({
    super.key,
    required this.index,
    required this.actorId,
    required this.actorName,
    required this.profilePath,
    this.department,
  });

  final int index;
  final String actorId;
  final String actorName;
  final String profilePath;
  final String? department;

  @override
  State<ActorManifestCard> createState() => _ActorManifestCardState();
}

class _ActorManifestCardState extends State<ActorManifestCard> {
  final ValueNotifier<bool> _hovered = ValueNotifier(false);

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  void _openDetails(BuildContext context) {
    context.push(
      '/people/${buildSeoSlug(widget.actorId, widget.actorName)}',
      extra: const {detailPresentationExtra: detailPresentationModal},
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final indexLabel = (widget.index + 1).toString().padLeft(3, '0');

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hovered.value = true,
      onExit: (_) => _hovered.value = false,
      child: GestureDetector(
        onTap: () => _openDetails(context),
        child: ValueListenableBuilder<bool>(
          valueListenable: _hovered,
          builder: (context, hovered, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ManifestIndex(index: indexLabel, hovered: hovered),
                const SizedBox(height: 8),
                Expanded(
                  child: _ManifestPortrait(
                    profilePath: widget.profilePath,
                    hovered: hovered,
                    borderColor: theme.dividerColor,
                  ),
                ),
                const SizedBox(height: 10),
                _ManifestCaption(
                  name: widget.actorName,
                  department: widget.department,
                  hovered: hovered,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ManifestIndex extends StatelessWidget {
  const _ManifestIndex({required this.index, required this.hovered});

  final String index;
  final bool hovered;

  @override
  Widget build(BuildContext context) {
    final color = hovered
        ? Theme.of(context).colorScheme.onSurface
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
    return Row(
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            letterSpacing: 2,
            color: color,
          ),
          child: Text(index),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 1,
            color: color.withValues(alpha: hovered ? 0.8 : 0.25),
          ),
        ),
      ],
    );
  }
}

class _ManifestPortrait extends StatelessWidget {
  const _ManifestPortrait({
    required this.profilePath,
    required this.hovered,
    required this.borderColor,
  });

  final String profilePath;
  final bool hovered;
  final Color borderColor;

  static const _grayscaleMatrix = <double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ];

  static const _identityMatrix = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 1, 0,
  ];

  /// Interpolates from grayscale (t = 0) to full color (t = 1).
  static ColorFilter _saturationFilter(double t) {
    final m = List<double>.generate(
      20,
      (i) => _grayscaleMatrix[i] + (_identityMatrix[i] - _grayscaleMatrix[i]) * t,
    );
    return ColorFilter.matrix(m);
  }

  @override
  Widget build(BuildContext context) {
    final image = profilePath.isNotEmpty
        ? Image.network(
            ApiConstants.movieImageBaseUrlw500 + profilePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : _placeholder();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        border: Border.all(
          color: hovered
              ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
              : borderColor.withValues(alpha: 0.15),
        ),
      ),
      child: ClipRect(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: hovered ? 1 : 0),
          duration: const Duration(milliseconds: 350),
          builder: (context, t, child) {
            return ColorFiltered(
              colorFilter: _saturationFilter(t),
              child: child,
            );
          },
          child: AspectRatio(aspectRatio: 2 / 3, child: image),
        ),
      ),
    );
  }

  Widget _placeholder() =>
      Image.asset(noProfilePic, fit: BoxFit.cover);
}

class _ManifestCaption extends StatelessWidget {
  const _ManifestCaption({
    required this.name,
    required this.department,
    required this.hovered,
  });

  final String name;
  final String? department;
  final bool hovered;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: hovered
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.75),
          ),
          child: Text(
            name.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (department != null && department!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            department!.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 2.4,
              color: scheme.onSurface.withValues(alpha: 0.35),
            ),
          ),
        ],
      ],
    );
  }
}
