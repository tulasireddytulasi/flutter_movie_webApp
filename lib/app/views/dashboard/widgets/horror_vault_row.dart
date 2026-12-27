import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/core/utils/constants.dart';
import 'package:moviewebapp/app/models/theme_row.dart';
import 'package:moviewebapp/app/views/widgets/movies_card.dart';

/// The horror-themed dashboard row: an ornate gothic frame ("vault") wrapping a
/// horizontal strip of uploaded theme-row images. Rendered entirely in code —
/// the filigree border, rail ornaments, crescent and claw marks are painted,
/// only the card artwork itself comes from the `theme_rows` table.
class HorrorVaultRow extends StatefulWidget {
  const HorrorVaultRow({super.key, this.onEnter});

  /// Called when the ENTER VAULT pill is tapped (e.g. push the horror screen).
  final VoidCallback? onEnter;

  @override
  State<HorrorVaultRow> createState() => _HorrorVaultRowState();
}

class _HorrorVaultRowState extends State<HorrorVaultRow> {
  late final Future<List<ThemeRow>> _rows = AppwriteService()
      .fetchThemeRows(Constants.horrorThemeId)
      .then((rows) => rows.map(ThemeRow.fromJson).where((row) => row.isActive).toList());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ThemeRow>>(
      future: _rows,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const <ThemeRow>[];
        final loading = snapshot.connectionState == ConnectionState.waiting;

        // Nothing configured for this theme — collapse the row entirely.
        if (!loading && rows.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0B0507),
              boxShadow: [
                BoxShadow(color: Color(0x55A01616), blurRadius: 34, spreadRadius: -6),
              ],
            ),
            child: CustomPaint(
              painter: _VaultFramePainter(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 20, 12, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _VaultHeader(onEnter: widget.onEnter),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: MoviesCard.widthFor(context) / _cardAspect,
                      child: loading
                          ? const Center(
                              child: SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: rows.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, index) => _VaultCard(row: rows[index]),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

const double _cardAspect = 2 / 3;

class _VaultHeader extends StatefulWidget {
  const _VaultHeader({required this.onEnter});

  final VoidCallback? onEnter;

  @override
  State<_VaultHeader> createState() => _VaultHeaderState();
}

class _VaultHeaderState extends State<_VaultHeader> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Row(
      children: [
        const Expanded(child: _BuzzTitle()),
        const SizedBox(width: 8),
        const _ClawMarks(),
        const SizedBox(width: 8),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onEnter,
            child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(horizontal: width < 600 ? 10 : 16, vertical: 8),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _hovered ? const Color(0xFFFF4D4D) : const Color(0xFFC22A2A),
                width: 1.2,
              ),
              gradient: const LinearGradient(
                colors: [Color(0xFF3A0B0B), Color(0xFF200505)],
              ),
              boxShadow: _hovered
                  ? const [
                      BoxShadow(color: Color(0xAAFF2020), blurRadius: 18, spreadRadius: 1),
                      BoxShadow(color: Color(0x55FF2020), blurRadius: 34),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'VIEW ALL',
                  style: TextStyle(
                    fontSize: width < 600 ? 9.5 : 11,
                    letterSpacing: width < 600 ? 1.5 : 2.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.redAccent.shade100,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, size: 16, color: Colors.redAccent.shade100),
              ],
            ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The vault title with the neon-sign buzz: a quick double-blink every 3
/// seconds, the same pattern as the OPEN LATE sign in the V4 mockup.
class _BuzzTitle extends StatefulWidget {
  const _BuzzTitle();

  @override
  State<_BuzzTitle> createState() => _BuzzTitleState();
}

class _BuzzTitleState extends State<_BuzzTitle> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3));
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

  /// Glow level for a 0..1 position in the 3s cycle: bright, two quick dips at
  /// the start of each cycle, then steady light for the rest.
  static double _glow(double t) {
    if (t < 0.03) return 0.4;
    if (t < 0.06) return 1.0;
    if (t < 0.09) return 0.55;
    if (t < 0.12) return 1.0;
    return 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glow = _glow(_controller.value);
        return Opacity(
          opacity: 0.55 + 0.45 * glow,
          child: Text(
            'THE HORROR COLLECTION',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cinzel(
              fontSize: width < 600 ? 15.0 : 24.0,
              fontWeight: FontWeight.w700,
              letterSpacing: width < 600 ? 2 : 4,
              color: const Color(0xFFD93636),
              shadows: [
                Shadow(color: const Color(0x99FF2020).withValues(alpha: 0.6 * glow), blurRadius: 16 * glow),
                Shadow(color: const Color(0xFFFF3030).withValues(alpha: 0.35 * glow), blurRadius: 34 * glow),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VaultCard extends StatelessWidget {
  const _VaultCard({required this.row});

  final ThemeRow row;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MoviesCard.widthFor(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: AspectRatio(
          aspectRatio: _cardAspect,
          child: Image.network(
            R2Config.sizedImageUrl(row.imageUrl, width: 440),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three torn diagonal streaks, like claws raked beside the title.
class _ClawMarks extends StatelessWidget {
  const _ClawMarks();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(18, 22), painter: _ClawPainter());
  }
}

class _ClawPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD93636)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 3; i++) {
      final x = 3.0 + i * 6;
      canvas.drawLine(Offset(x + 4, 1), Offset(x - 3, size.height - 2), paint);
    }
  }

  @override
  bool shouldRepaint(_ClawPainter oldDelegate) => false;
}

/// Paints the ornate vault frame: a double hairline border, mirrored filigree
/// scrollwork in all four corners, centered ornaments on the top and bottom
/// rails, and the blood-red crescent crowning the top edge.
class _VaultFramePainter extends CustomPainter {
  static const _line = Color(0xFF6E5636);
  static const _lineDim = Color(0xFF4A3A22);
  static const _blood = Color(0xFFD93636);

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = _line;
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = _lineDim;

    canvas.drawRect(Rect.fromLTRB(1, 1, size.width - 1, size.height - 1), outer);
    canvas.drawRect(Rect.fromLTRB(7, 7, size.width - 7, size.height - 7), inner);

    _corners(canvas, size);
    _railOrnament(canvas, Offset(size.width / 2, 7));
    _railOrnament(canvas, Offset(size.width / 2, size.height - 7));
    _crescent(canvas, Offset(size.width / 2, -1));
  }

  /// Draws one scrollwork corner at the top-left of the frame, then mirrors it
  /// into the remaining three corners.
  void _corners(Canvas canvas, Size size) {
    void corner(Alignment at) {
      canvas.save();
      canvas.translate(at.x < 0 ? 0 : size.width, at.y < 0 ? 0 : size.height);
      canvas.scale(at.x < 0 ? 1 : -1, at.y < 0 ? 1 : -1);
      _scrollwork(canvas);
      canvas.restore();
    }

    corner(Alignment.topLeft);
    corner(Alignment.topRight);
    corner(Alignment.bottomLeft);
    corner(Alignment.bottomRight);
  }

  /// Filigree drawn inside an ~120x118 box with its origin at the top-left
  /// corner of the frame. A sweeping vine with spiral tendrils and leaf darts.
  void _scrollwork(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = _line;
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = _lineDim;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = _line;

    // Main vine: rises along the left edge then sweeps across the top rail.
    final vine = Path()
      ..moveTo(10, 116)
      ..cubicTo(12, 78, 24, 58, 52, 40)
      ..cubicTo(72, 28, 92, 16, 118, 10);
    canvas.drawPath(vine, paint);

    // Spiral tendril at the vine's top end (curling back along the top rail).
    final spiralTop = Path()
      ..moveTo(118, 10)
      ..cubicTo(96, 8, 80, 14, 76, 26)
      ..cubicTo(73, 35, 82, 40, 88, 35)
      ..cubicTo(93, 31, 90, 24, 84, 25);
    canvas.drawPath(spiralTop, thin);

    // Spiral tendril at the vine's base (curling along the left rail).
    final spiralSide = Path()
      ..moveTo(10, 116)
      ..cubicTo(14, 96, 10, 80, 20, 66)
      ..cubicTo(26, 58, 36, 60, 36, 68)
      ..cubicTo(36, 75, 29, 78, 25, 73);
    canvas.drawPath(spiralSide, thin);

    // Inner counter-curl for fullness.
    final counter = Path()
      ..moveTo(34, 96)
      ..cubicTo(44, 74, 60, 58, 84, 44)
      ..cubicTo(94, 38, 104, 32, 112, 24);
    canvas.drawPath(counter, thin);

    // Leaf darts: small filled lozenges off the main stem.
    void leaf(double x, double y, double angle) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 14, height: 4.5), fill);
      canvas.restore();
    }

    leaf(30, 66, -0.9);
    leaf(58, 34, -0.5);
    leaf(88, 20, -0.35);

    // Corner knot where the vine turns.
    canvas.drawCircle(const Offset(14, 14), 2.4, fill);
  }

  /// Small centered flourish on a rail: a lozenge flanked by two curls.
  void _railOrnament(Canvas canvas, Offset center) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _line;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = _line;

    // Diamond lozenge.
    final lozenge = Path()
      ..moveTo(center.dx, center.dy - 7)
      ..lineTo(center.dx + 5, center.dy)
      ..lineTo(center.dx, center.dy + 7)
      ..lineTo(center.dx - 5, center.dy)
      ..close();
    canvas.drawPath(lozenge, fill);

    // Symmetric outward curls.
    for (final dir in [-1.0, 1.0]) {
      final curl = Path()
        ..moveTo(center.dx + 8 * dir, center.dy)
        ..cubicTo(
          center.dx + 20 * dir, center.dy - 5,
          center.dx + 30 * dir, center.dy - 5,
          center.dx + 38 * dir, center.dy,
        );
      canvas.drawPath(curl, paint);
      canvas.drawCircle(Offset(center.dx + 40 * dir, center.dy), 1.6, fill);
    }
  }

  /// Blood-red crescent crowning the top rail — the vault's moon.
  void _crescent(Canvas canvas, Offset center) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center.translate(0, 9), radius: 9))
      ..addOval(Rect.fromCircle(center: center.translate(3.5, 6), radius: 8));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _blood
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3),
    );
  }

  @override
  bool shouldRepaint(_VaultFramePainter oldDelegate) => false;
}
