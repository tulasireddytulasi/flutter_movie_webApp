import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:provider/provider.dart';

/// A bordered frame that renders its child grayscale or in color based on
/// the global [DesaturationProvider] switch. [active] only sharpens the
/// border. Shared by the sci-fi "manifest" surfaces.
class DesaturatingFrame extends StatelessWidget {
  const DesaturatingFrame({
    super.key,
    this.active = false,
    required this.child,
    this.aspectRatio,
    this.borderRadius = 0,
  });

  final bool active;
  final Widget child;
  final double? aspectRatio;
  final double borderRadius;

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
  static ColorFilter saturationFilter(double t) {
    final m = List<double>.generate(
      20,
      (i) => _grayscaleMatrix[i] + (_identityMatrix[i] - _grayscaleMatrix[i]) * t,
    );
    return ColorFilter.matrix(m);
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = active
        ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
        : Theme.of(context).dividerColor.withValues(alpha: 0.15);

    final desaturated = context.watch<DesaturationProvider>().enabled;

    Widget content = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: desaturated ? 0 : 1),
      duration: const Duration(milliseconds: 350),
      builder: (context, t, child) =>
          ColorFiltered(colorFilter: saturationFilter(t), child: child),
      child: aspectRatio != null
          ? AspectRatio(aspectRatio: aspectRatio!, child: child)
          : child,
    );

    content = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: content,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: content,
    );
  }
}
