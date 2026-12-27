import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/emblem_painter.dart';

/// The arched frame used by every file card (and the featured dossier
/// thumbnail): 50%/20% elliptical top corners, crimson hairline, inner
/// vignette and the faint crosshair etched across the middle.
class ArchFrame extends StatelessWidget {
  const ArchFrame({
    super.key,
    required this.width,
    required this.label,
    this.sealed = false,
    this.hovered = false,
    this.imageUrl,
  });

  final double width;
  final String label;
  final bool sealed;
  final bool hovered;

  /// Optional poster to fill the arch; [label] shows when absent/broken.
  final String? imageUrl;

  /// The arch shape used for both the border and the clip.
  static BorderRadius borderRadiusFor(double width, double height) => BorderRadius.only(
    topLeft: Radius.elliptical(width / 2, height * 0.2),
    topRight: Radius.elliptical(width / 2, height * 0.2),
    bottomLeft: const Radius.circular(3),
    bottomRight: const Radius.circular(3),
  );

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2 / 3.1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final radius = borderRadiusFor(constraints.maxWidth, constraints.maxHeight);
          return ClipRRect(
            borderRadius: radius,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: ArchiveColors.crimson.withValues(alpha: hovered ? 0.9 : 0.3)),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  transform: GradientRotation(170 * 3.14159 / 180),
                  colors: [Color(0xFF160F11), Color(0xFF0B0708)],
                ),
                boxShadow: hovered ? const [BoxShadow(color: Color(0x807D1018), blurRadius: 26)] : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null)
                    Image.network(imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                  // Inner vignette standing in for `inset 0 0 34px black`.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 1.15,
                        colors: [Colors.transparent, Color(0xCC000000)],
                        stops: [0.55, 1.0],
                      ),
                    ),
                  ),
                  // The ::after crosshair: vertical hairline + one at 60%.
                  const CustomPaint(painter: _CrosshairPainter()),
                  // Blood drip, animated downward on hover.
                  Positioned(
                    top: 0,
                    left: 14,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOut,
                      width: 5,
                      height: hovered ? 34 : 0,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [ArchiveColors.crimson, Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  if (imageUrl == null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: ArchiveFonts.mono(
                            fontSize: 9,
                            letterSpacing: 2,
                            color: ArchiveColors.bone.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                    ),
                  if (sealed)
                    Positioned(
                      top: 8,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: PentagramSeal(size: 22, color: ArchiveColors.crimson.withValues(alpha: 0.8)),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ArchiveColors.boneFaint.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), paint);
    canvas.drawLine(Offset(0, size.height * 0.6), Offset(size.width, size.height * 0.6), paint);
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) => false;
}

/// One file card in a chapter row: arch thumbnail, `001 ─ NAME` meta line,
/// five skull marks and the latin file tag.
class ArchiveCard extends StatefulWidget {
  const ArchiveCard({
    super.key,
    required this.title,
    required this.index,
    required this.latin,
    this.width = 152,
    this.posterPath,
    this.movieId,
  });

  final String title;
  final int index;
  final String latin;
  final double width;

  /// TMDB `poster_path`; when present the poster fills the arch.
  final String? posterPath;

  /// TMDB movie id; when present tapping the card pushes `/movie/{id}`.
  final int? movieId;

  @override
  State<ArchiveCard> createState() => _ArchiveCardState();
}

class _ArchiveCardState extends State<ArchiveCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    // Same rules as the mockup: every 4th card is sealed; skulls lit =
    // 2 + title.length % 4.
    final sealed = (widget.index + 1) % 4 == 0;
    final litMarks = 2 + widget.title.length % 4;
    final poster = widget.posterPath;
    final imageUrl = (poster != null && poster.isNotEmpty) ? ApiConstants.movieImageBaseUrlw500 + poster : null;

    return MouseRegion(
      cursor: widget.movieId != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.movieId == null ? null : () => context.push('/movie/${widget.movieId}'),
        child: SizedBox(
          width: widget.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ArchFrame(
                width: widget.width,
                label: widget.title,
                sealed: sealed,
                hovered: _hovered,
                imageUrl: imageUrl,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '${(widget.index + 1).toString().padLeft(3, '0')} ─',
                    style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 1.5, color: ArchiveColors.crimson),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ArchiveFonts.mono(fontSize: 11, letterSpacing: 1.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: List.generate(
                  5,
                  (k) => Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: SkullMark(size: 8, color: k < litMarks ? ArchiveColors.blood : ArchiveColors.boneFaint),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${widget.latin} · FILE',
                style: ArchiveFonts.mono(
                  fontSize: 9,
                  letterSpacing: 1.5,
                  color: ArchiveColors.bone.withValues(alpha: 0.26),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
