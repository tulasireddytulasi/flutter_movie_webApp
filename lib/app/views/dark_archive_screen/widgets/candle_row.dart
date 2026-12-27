import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';

/// The three flickering candles that sit below the hero. Each flame scales
/// and skews on a 0.3s alternate loop with a staggered start delay.
class CandleRow extends StatelessWidget {
  const CandleRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Candle(),
          SizedBox(width: 30),
          _Candle(delay: Duration(milliseconds: 130)),
          SizedBox(width: 30),
          _Candle(delay: Duration(milliseconds: 220)),
        ],
      ),
    );
  }
}

class _Candle extends StatefulWidget {
  const _Candle({this.delay = Duration.zero});

  final Duration delay;

  @override
  State<_Candle> createState() => _CandleState();
}

class _CandleState extends State<_Candle> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations || _controller.isAnimating) return;
    if (widget.delay == Duration.zero) {
      _controller.repeat(reverse: true);
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // CSS `flick`: scaleY 1 → 1.3 with a 3deg skew, origin at the base.
            final t = _controller.value;
            return Transform.scale(
              scaleY: 1 + 0.3 * t,
              alignment: Alignment.bottomCenter,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.skewX(t * 3 * math.pi / 180),
                child: child,
              ),
            );
          },
          child: Container(
            width: 5,
            height: 9,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.only(
                topLeft: Radius.elliptical(2.5, 5.4),
                topRight: Radius.elliptical(2.5, 5.4),
                bottomLeft: Radius.elliptical(2.5, 3.6),
                bottomRight: Radius.elliptical(2.5, 3.6),
              ),
              gradient: RadialGradient(
                center: Alignment(0, 0.4),
                radius: 0.8,
                colors: [Color(0xFFFFD98A), ArchiveColors.ember],
              ),
              boxShadow: [
                BoxShadow(color: Color(0x73FF5A1F), blurRadius: 12, spreadRadius: 3),
              ],
            ),
          ),
        ),
        Container(width: 7, height: 22, color: ArchiveColors.bone.withValues(alpha: 0.7)),
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: const Color(0xFF3A2A22),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}
