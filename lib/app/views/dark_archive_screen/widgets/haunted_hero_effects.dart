import 'dart:math' as math;

import 'package:flutter/material.dart';

class HauntedHeroEffects extends StatefulWidget {
  const HauntedHeroEffects({super.key});

  @override
  State<HauntedHeroEffects> createState() => _HauntedHeroEffectsState();
}

class _HauntedHeroEffectsState extends State<HauntedHeroEffects>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 36));
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  void _syncMotion() {
    final enabled = _foreground && TickerMode.valuesOf(context).enabled && !MediaQuery.disableAnimationsOf(context);
    if (enabled && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!enabled) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(child: CustomPaint(painter: _HauntedPainter(_clock))),
      ),
    );
  }
}

class _HauntedPainter extends CustomPainter {
  _HauntedPainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  double _pulse(double time, double start, double duration) {
    final progress = (time - start) / duration;
    if (progress <= 0 || progress >= 1) return 0;
    return math.sin(progress * math.pi);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock.value * 36;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final lightning = _pulse(time, 8, 0.7) * 0.24 + _pulse(time, 25, 1.1) * 0.18;
    if (lightning > 0) {
      final sky = Rect.fromCenter(
        center: Offset(size.width * 0.66, size.height * 0.16),
        width: size.width * 1.1,
        height: size.height * 1.15,
      );
      canvas.drawOval(
        sky,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFBDCFEE).withValues(alpha: lightning),
              const Color(0x00BDCFEE),
            ],
          ).createShader(sky),
      );
    }
    for (var i = 0; i < 6; i++) {
      final phase = time / 36 * math.pi * 2 + i * 1.4;
      final center = Offset(
        size.width * (i / 5 + math.sin(phase) * 0.12),
        size.height * (0.68 + math.sin(phase * 2 + i) * 0.045),
      );
      final fog = Rect.fromCenter(center: center, width: size.width * 0.62, height: size.height * (0.2 + i % 2 * 0.06));
      canvas.drawOval(
        fog,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFACB8BC).withValues(alpha: 0.095 + math.sin(phase) * 0.025),
              const Color(0x00ACB8BC),
            ],
          ).createShader(fog),
      );
    }
    _flock(canvas, size, time, 13, false);
    _flock(canvas, size, time, 30, true);
    canvas.restore();
  }

  void _flock(Canvas canvas, Size size, double time, double start, bool reverse) {
    final progress = (time - start) / 4.5;
    if (progress <= 0 || progress >= 1) return;
    final visibility = math.min(1.0, math.min(progress, 1 - progress) * 8);
    final paint = Paint()..color = const Color(0xFF08090D).withValues(alpha: visibility * 0.9);
    for (var i = 0; i < 4; i++) {
      final x = reverse ? 1.12 - progress * 1.24 : progress * 1.24 - 0.12;
      final y = 0.24 + i * 0.045 + math.sin(progress * 7 + i) * 0.035;
      canvas.save();
      canvas.translate(size.width * x - i * 22, size.height * y);
      final span = (size.width / 110).clamp(6.0, 12.0).toDouble();
      final flap = math.sin(time * 16 + i * 1.7) * span * 0.65;
      final path = Path()
        ..moveTo(0, 2)
        ..quadraticBezierTo(-span * 0.5, flap - 4, -span, flap)
        ..lineTo(-span * 0.55, 3)
        ..lineTo(-span * 0.2, 2)
        ..lineTo(0, 5)
        ..lineTo(span * 0.2, 2)
        ..lineTo(span * 0.55, 3)
        ..lineTo(span, flap)
        ..quadraticBezierTo(span * 0.5, flap - 4, 0, 2)
        ..close();
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _HauntedPainter oldDelegate) => oldDelegate.clock != clock;
}
