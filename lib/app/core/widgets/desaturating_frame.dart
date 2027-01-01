import 'package:flutter/material.dart';

/// A bordered frame that renders its child grayscale or in color.
/// [desaturated] selects the grayscale look; [active] only sharpens the
/// border. Shared by the sci-fi "manifest" surfaces.
class DesaturatingFrame extends StatelessWidget {
  const DesaturatingFrame({
    super.key,
    required this.desaturated,
    this.active = false,
    required this.child,
    this.aspectRatio,
    this.borderRadius = 0,
    this.activeBorderColor,
    this.borderWidth = 1,
  });

  final bool desaturated;
  final bool active;
  final Widget child;
  final double? aspectRatio;
  final double borderRadius;
  final Color? activeBorderColor;
  final double borderWidth;

  static const _grayscaleFilter = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final borderColor = active
        ? activeBorderColor ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
        : Theme.of(context).dividerColor.withValues(alpha: 0.15);

    Widget content = aspectRatio != null
        ? AspectRatio(aspectRatio: aspectRatio!, child: child)
        : child;

    if (desaturated) {
      content = ColorFiltered(colorFilter: _grayscaleFilter, child: content);
    }
    if (borderRadius > 0) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: borderRadius > 0 ? BorderRadius.circular(borderRadius) : null,
      ),
      child: content,
    );
  }
}
