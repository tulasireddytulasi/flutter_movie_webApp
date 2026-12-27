import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The rising ember field that drifts over the whole archive page. Painted
/// particles only — 22 embers on randomized 11-29s loops, matching the
/// mockup's `.ember` elements and `rise` keyframes.
class EmbersLayer extends StatefulWidget {
  const EmbersLayer({super.key});

  @override
  State<EmbersLayer> createState() => _EmbersLayerState();
}

class _EmbersLayerState extends State<EmbersLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  final _clock = Stopwatch()..start();
  late final List<_Ember> _embers;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(1897);
    _embers = List.generate(
      22,
      (_) => _Ember(
        x: rng.nextDouble(),
        size: 2 + rng.nextDouble() * 4,
        duration: 11 + rng.nextDouble() * 18,
        delay: rng.nextDouble() * 18,
      ),
    );
    _ticker = AnimationController(vsync: this, duration: const Duration(seconds: 1));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_ticker.isAnimating) {
      _ticker.repeat();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ticker,
        builder: (context, child) => CustomPaint(
          painter: _EmbersPainter(_embers, _clock.elapsedMilliseconds / 1000),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Ember {
  const _Ember({required this.x, required this.size, required this.duration, required this.delay});

  final double x;
  final double size;
  final double duration;
  final double delay;
}

class _EmbersPainter extends CustomPainter {
  const _EmbersPainter(this.embers, this.time);

  final List<_Ember> embers;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    for (final ember in embers) {
      final p = ((time + ember.delay) / ember.duration) % 1.0;
      // CSS `rise`: fade in over the first 15%, out across the rest,
      // traveling from 105vh to -8vh while drifting -3vw.
      final opacity = p < 0.15 ? 0.8 * (p / 0.15) : 0.8 * (1 - (p - 0.15) / 0.85).clamp(0.0, 1.0);
      final center = Offset(
        ember.x * size.width - 0.03 * size.width * p,
        (1.05 - 1.13 * p) * size.height,
      );
      // No MaskFilter here — a per-particle saveLayer blur was the scroll
      // jank's main cost, and a 0.6px blur is invisible on a radial falloff.
      canvas.drawCircle(
        center,
        ember.size,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFB37A).withValues(alpha: opacity),
              const Color(0xFFFFB37A).withValues(alpha: 0),
            ],
            stops: const [0.0, 0.7],
          ).createShader(Rect.fromCircle(center: center, radius: ember.size)),
      );
    }
  }

  @override
  bool shouldRepaint(_EmbersPainter oldDelegate) => oldDelegate.time != time;
}
