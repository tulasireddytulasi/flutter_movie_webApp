import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';

/// The hero banner: v3's moonlit castle over v5's burning horizon, painted
/// entirely in code from the mockup's 1200x440 SVG scene. Two bats drift
/// across the sky on the same loop as the mockup's SMIL animations.
class ArchiveHero extends StatefulWidget {
  const ArchiveHero({super.key, this.height = 440});

  final double height;

  @override
  State<ArchiveHero> createState() => _ArchiveHeroState();
}

class _ArchiveHeroState extends State<ArchiveHero> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 11));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ClipRect stands in for the mockup's `.hero { overflow:hidden }` —
          // the hell-glow ellipse extends past the painted 440px scene.
          ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // The expensive scene rasterizes once; only the two bat
                // paths repaint each frame.
                const CustomPaint(painter: _CastleScenePainter()),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => CustomPaint(
                    painter: _BatsPainter(t: _controller.value),
                  ),
                ),
              ],
            ),
          ),
          // Fade into the page background at the bottom edge.
          const Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 90,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, ArchiveColors.bg],
                    stops: [0.0, 0.75],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ARCHIVUM OCCULTUM · GRIMORIUM CINEMATICUM',
                    textAlign: TextAlign.center,
                    style: ArchiveFonts.mono(
                      fontSize: narrow ? 8 : 10,
                      letterSpacing: narrow ? 3 : 6,
                      color: ArchiveColors.crimson,
                    ),
                  ),
                  SizedBox(height: narrow ? 10 : 14),
                  Text(
                    'CASTELLANUM',
                    style: ArchiveFonts.serif(
                      fontSize: narrow ? 34 : 56,
                      letterSpacing: narrow ? 10 : 16,
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 30, offset: Offset(0, 2)),
                        Shadow(color: Color(0x66CF2A1F), blurRadius: 60),
                      ],
                    ),
                  ),
                  SizedBox(height: narrow ? 10 : 14),
                  Text(
                    '0074 ENTRIES · 0666 SOULS · CANDLELIT SINCE 1897',
                    textAlign: TextAlign.center,
                    style: ArchiveFonts.mono(
                      fontSize: narrow ? 8.5 : 11,
                      letterSpacing: narrow ? 2 : 4,
                      color: ArchiveColors.boneDim,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The mockup uses `preserveAspectRatio="xMidYMax slice"`: scale the
/// 1200x440 viewBox to cover, anchored bottom-center.
void _coverScene(Canvas canvas, Size size) {
  final scale = math.max(size.width / 1200, size.height / 440);
  canvas.translate((size.width - 1200 * scale) / 2, size.height - 440 * scale);
  canvas.scale(scale);
}

/// Paints the static castle scene — rasterized once, so the bat loop does
/// not force the whole gradient-heavy scene to repaint every frame.
class _CastleScenePainter extends CustomPainter {
  const _CastleScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _coverScene(canvas, size);

    _sky(canvas);
    _moon(canvas);
    _hellGlow(canvas);
    _ridge(canvas);
    _castle(canvas);
    _frontRidge(canvas);
    _trees(canvas);
    _fog(canvas);

    canvas.restore();
  }

  void _sky(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1200, 440),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF120A0F), Color(0xFF1D0F15), Color(0xFF43100D)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(0, 0, 1200, 440)),
    );
  }

  void _moon(Canvas canvas) {
    canvas.drawCircle(
      const Offset(640, 140),
      115,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE8DFD2).withValues(alpha: 0.95),
            const Color(0xFFC9BFAE).withValues(alpha: 0.5),
            const Color(0xFFC9BFAE).withValues(alpha: 0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: const Offset(640, 140), radius: 115)),
    );
    canvas.drawCircle(const Offset(640, 140), 50, Paint()..color = const Color(0xFFDCD4C4));
    canvas.drawCircle(const Offset(652, 132), 8, Paint()..color = const Color(0xB3CFC6B4));
    canvas.drawCircle(const Offset(628, 154), 5, Paint()..color = const Color(0x99CFC6B4));
  }

  void _hellGlow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(600, 430), width: 1120, height: 260),
      Paint()
        ..shader = RadialGradient(
          colors: [
            ArchiveColors.ember.withValues(alpha: 0.55),
            ArchiveColors.ember.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCenter(center: const Offset(600, 430), width: 1120, height: 260)),
    );
  }

  void _ridge(Canvas canvas) {
    final path = Path()
      ..moveTo(0, 320)
      ..lineTo(150, 250)
      ..lineTo(290, 305)
      ..lineTo(420, 240)
      ..lineTo(560, 300)
      ..lineTo(700, 235)
      ..lineTo(860, 300)
      ..lineTo(1030, 245)
      ..lineTo(1200, 310)
      ..lineTo(1200, 440)
      ..lineTo(0, 440)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF140A0F));
  }

  void _castle(Canvas canvas) {
    final dark = Paint()..color = const Color(0xFF080406);
    canvas.drawRect(const Rect.fromLTWH(480, 200, 30, 130), dark);
    canvas.drawPath(Path()
      ..moveTo(475, 200)
      ..lineTo(495, 140)
      ..lineTo(515, 200)
      ..close(), dark);
    canvas.drawRect(const Rect.fromLTWH(540, 170, 46, 160), dark);
    canvas.drawPath(Path()
      ..moveTo(534, 170)
      ..lineTo(563, 100)
      ..lineTo(592, 170)
      ..close(), dark);
    canvas.drawRect(const Rect.fromLTWH(610, 215, 26, 115), dark);
    canvas.drawPath(Path()
      ..moveTo(605, 215)
      ..lineTo(623, 160)
      ..lineTo(641, 215)
      ..close(), dark);
    canvas.drawRect(const Rect.fromLTWH(500, 250, 140, 80), dark);
    // Inverted cross crowning the tall tower.
    canvas.drawRect(const Rect.fromLTWH(559, 80, 8, 30), dark);
    canvas.drawRect(const Rect.fromLTWH(550, 102, 26, 7), dark);

    // Ember-lit windows.
    final window = Paint()..color = ArchiveColors.ember;
    canvas.drawRect(const Rect.fromLTWH(552, 200, 4, 8), window..color = ArchiveColors.ember.withValues(alpha: 0.9));
    canvas.drawRect(const Rect.fromLTWH(570, 230, 4, 8), window..color = ArchiveColors.ember.withValues(alpha: 0.6));
    canvas.drawRect(const Rect.fromLTWH(488, 240, 3, 6), window..color = ArchiveColors.ember.withValues(alpha: 0.7));
    canvas.drawRect(const Rect.fromLTWH(618, 250, 3, 6), window..color = ArchiveColors.ember.withValues(alpha: 0.8));
  }

  void _frontRidge(Canvas canvas) {
    final path = Path()
      ..moveTo(0, 390)
      ..lineTo(200, 335)
      ..lineTo(400, 385)
      ..lineTo(620, 340)
      ..lineTo(820, 385)
      ..lineTo(1200, 350)
      ..lineTo(1200, 440)
      ..lineTo(0, 440)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF080406));
  }

  void _trees(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0xFF080406)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(Path()
      ..moveTo(180, 400)
      ..lineTo(182, 350)
      ..moveTo(182, 365)
      ..lineTo(168, 345)
      ..moveTo(182, 360)
      ..lineTo(196, 340), paint);
    canvas.drawPath(Path()
      ..moveTo(950, 400)
      ..lineTo(953, 345)
      ..moveTo(953, 362)
      ..lineTo(938, 342)
      ..moveTo(953, 355)
      ..lineTo(968, 335), paint);
  }

  void _fog(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 300, 1200, 140),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF3A2530).withValues(alpha: 0),
            const Color(0xFF3A2530).withValues(alpha: 0.35),
          ],
        ).createShader(const Rect.fromLTWH(0, 300, 1200, 140)),
    );
  }

  @override
  bool shouldRepaint(_CastleScenePainter oldDelegate) => false;
}

/// The two drifting bats — the only piece of the hero that repaints per frame.
class _BatsPainter extends CustomPainter {
  const _BatsPainter({required this.t});

  /// 0..1 position in the shared 11s animation loop.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _coverScene(canvas, size);
    final dark = Paint()..color = const Color(0xFF080406);
    // Bat 1: translate 0 → (30,-14) → 0 over the 11s loop.
    final a1 = math.sin(t * 2 * math.pi);
    _bat(canvas, Offset(330 + 15 * (1 + a1), 120 - 7 * (1 + a1)), 1.0, dark);
    // Bat 2: translate 0 → (-26,12) → 0 over a 13s loop (t is on an 11s cycle).
    final a2 = math.sin(t * 2 * math.pi * 11 / 13);
    _bat(canvas, Offset(840 - 13 * (1 + a2), 84 + 6 * (1 + a2)), 0.75, dark);
    canvas.restore();
  }

  /// The mockup's `q`-curve bat silhouette anchored at its path origin,
  /// scaled down for the smaller second bat.
  void _bat(Canvas canvas, Offset origin, double scale, Paint paint) {
    final path = Path()
      ..moveTo(0, 0)
      ..relativeQuadraticBezierTo(8, -8, 16, 0)
      ..relativeQuadraticBezierTo(8, -8, 16, 0)
      ..relativeQuadraticBezierTo(-8, 6, -16, 6)
      ..relativeQuadraticBezierTo(-8, 0, -16, -6)
      ..close();
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BatsPainter oldDelegate) => oldDelegate.t != t;
}
