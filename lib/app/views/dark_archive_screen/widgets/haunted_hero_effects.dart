import 'dart:math' as math;

import 'package:flutter/material.dart';

class HauntedHeroEffects extends StatefulWidget {
  const HauntedHeroEffects({super.key});

  @override
  State<HauntedHeroEffects> createState() => _HauntedHeroEffectsState();
}

class _HauntedHeroEffectsState extends State<HauntedHeroEffects>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 168));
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
  int _strike = -1;
  final List<({Path path, double width})> _bolts = [];

  void _prepareStrike(int strike) {
    if (_strike == strike) return;
    _strike = strike;
    _bolts.clear();
    final random = math.Random(strike + 731);
    var point = Offset(0.67 + random.nextDouble() * 0.1, -0.02);
    final main = Path()..moveTo(point.dx, point.dy);
    for (var i = 1; i <= 14; i++) {
      point = Offset(
        (point.dx + (random.nextDouble() - 0.5) * 0.065).clamp(0.59, 0.86).toDouble(),
        i * 0.037,
      );
      main.lineTo(point.dx, point.dy);
      if (i == 4 || i == 7 || i == 10) {
        var tip = point;
        final direction = random.nextBool() ? 1.0 : -1.0;
        final branch = Path()..moveTo(tip.dx, tip.dy);
        for (var j = 0; j < 5; j++) {
          tip += Offset(
            direction * (0.009 + random.nextDouble() * 0.018),
            0.014 + random.nextDouble() * 0.025,
          );
          branch.lineTo(tip.dx, tip.dy);
          if (j == 2) {
            final twig = Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(tip.dx - direction * 0.012, tip.dy + 0.019)
              ..lineTo(tip.dx - direction * 0.008, tip.dy + 0.04);
            _bolts.add((path: twig, width: 0.35));
          }
        }
        _bolts.add((path: branch, width: 0.65));
      }
    }
    _bolts.add((path: main, width: 1.25));
  }

  void _drawBolts(Canvas canvas, Size size, double strength) {
    final transform = Matrix4.diagonal3Values(size.width, size.height, 1);
    for (final bolt in _bolts) {
      final path = bolt.path.transform(transform.storage);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(
        path,
        paint
          ..strokeWidth = bolt.width * 7
          ..color = const Color(0xFF739CEB).withValues(alpha: strength * 0.08),
      );
      canvas.drawPath(
        path,
        paint
          ..strokeWidth = bolt.width * 3
          ..color = const Color(0xFFA9C8FF).withValues(alpha: strength * 0.25),
      );
      canvas.drawPath(
        path,
        paint
          ..strokeWidth = bolt.width
          ..color = const Color(0xFFEEF5FF).withValues(alpha: strength * 0.95),
      );
    }
  }

  double _pulse(double time, double start, double duration) {
    final progress = (time - start) / duration;
    if (progress <= 0 || progress >= 1) return 0;
    return math.sin(progress * math.pi);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock.value * 168;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final strikeTime = time % 8;
    final boltStrength = _pulse(strikeTime, 0, 0.22) +
        _pulse(strikeTime, 0.32, 0.28) * 0.55;
    final lightning = _pulse(strikeTime, 0, 0.7) * 0.24;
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
    if (boltStrength > 0) {
      _prepareStrike(time ~/ 8);
      _drawBolts(canvas, size, boltStrength);
    }
    _flock(canvas, size, time % 10.5, 0, (time ~/ 10.5).isOdd);
    canvas.restore();
  }

  void _flock(Canvas canvas, Size size, double time, double start, bool reverse) {
    final progress = (time - start) / 2.5;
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
