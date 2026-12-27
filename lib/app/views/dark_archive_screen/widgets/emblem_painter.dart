import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';

/// Chapter emblem drawn on the mockup's 34x34 SVG viewBox.
class EmblemIcon extends StatelessWidget {
  const EmblemIcon({super.key, required this.emblem, this.color = Colors.white, this.size = 34});

  final ArchiveEmblem emblem;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _EmblemPainter(emblem, color),
    );
  }
}

/// Small skull glyph (10x10 viewBox) used for the card "marks" rating.
class SkullMark extends StatelessWidget {
  const SkullMark({super.key, this.color = Colors.white, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SkullPainter(color),
    );
  }
}

/// Pentagram seal (24x24 viewBox) stamped on every fourth file card.
class PentagramSeal extends StatelessWidget {
  const PentagramSeal({super.key, this.color = Colors.white, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SealPainter(color),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.emblem, this.color);

  final ArchiveEmblem emblem;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 34, size.height / 34);

    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color;
    final stroke14 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color;
    final stroke16 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;

    switch (emblem) {
      case ArchiveEmblem.bat:
        canvas.drawPath(_bat(), fill);
      case ArchiveEmblem.wolf:
        canvas.drawPath(_wolf(), fill);
      case ArchiveEmblem.cross:
        canvas.drawPath(_cross(), fill);
      case ArchiveEmblem.coffin:
        canvas.drawPath(_coffin(), fill);
      case ArchiveEmblem.moon:
        canvas.drawPath(_moon(), fill);
      case ArchiveEmblem.pentagram:
        canvas.drawCircle(const Offset(17, 17), 14, stroke14);
        canvas.drawPath(_pentagramStar(), stroke14);
      case ArchiveEmblem.eye:
        canvas.drawPath(_eye(), stroke16);
        canvas.drawCircle(const Offset(17, 17), 4, fill);
      case ArchiveEmblem.horn:
        canvas.drawPath(_horn(), fill);
      case ArchiveEmblem.goat:
        canvas.drawPath(_goat(), fill..color = color.withValues(alpha: 0.9));
      case ArchiveEmblem.gate:
        canvas.drawPath(_gate(), fill);
    }

    canvas.restore();
  }

  Path _bat() => Path()
    ..moveTo(17, 14)
    ..relativeQuadraticBezierTo(-4, -6, -9, -3)
    ..relativeQuadraticBezierTo(-3, 1, -5, -2)
    ..relativeQuadraticBezierTo(1, 8, 5, 10)
    ..relativeQuadraticBezierTo(-1, 3, 1, 5)
    ..relativeQuadraticBezierTo(3, -4, 8, -4)
    ..relativeQuadraticBezierTo(5, 0, 8, 4)
    ..relativeQuadraticBezierTo(2, -2, 1, -5)
    ..relativeQuadraticBezierTo(4, -2, 5, -10)
    ..relativeQuadraticBezierTo(-2, 3, -5, 2)
    ..relativeQuadraticBezierTo(-5, -3, -9, 3)
    ..close();

  Path _wolf() => Path()
    ..moveTo(6, 6)
    ..relativeLineTo(6, 8)
    ..relativeLineTo(5, -2)
    ..relativeLineTo(5, 2)
    ..relativeLineTo(6, -8)
    ..relativeLineTo(-2, 10)
    ..relativeQuadraticBezierTo(0, 8, -9, 12)
    ..relativeQuadraticBezierTo(-9, -4, -9, -12)
    ..close();

  Path _cross() => Path()
    ..moveTo(14, 4)
    ..lineTo(20, 4)
    ..lineTo(20, 12)
    ..lineTo(28, 12)
    ..lineTo(28, 18)
    ..lineTo(20, 18)
    ..lineTo(20, 30)
    ..lineTo(14, 30)
    ..lineTo(14, 18)
    ..lineTo(6, 18)
    ..lineTo(6, 12)
    ..lineTo(14, 12)
    ..close();

  Path _coffin() => Path()
    ..moveTo(11, 4)
    ..lineTo(23, 4)
    ..relativeLineTo(5, 8)
    ..relativeLineTo(-4, 18)
    ..lineTo(10, 30)
    ..relativeLineTo(-4, -18)
    ..close();

  Path _moon() => Path()
    ..moveTo(21, 4)
    ..relativeArcToPoint(const Offset(9, 22),
        radius: const Radius.circular(13), largeArc: true, clockwise: false)
    ..relativeArcToPoint(const Offset(-9, -22), radius: const Radius.circular(11))
    ..close();

  Path _pentagramStar() => Path()
    ..moveTo(17, 4)
    ..lineTo(21.7, 24.6)
    ..lineTo(3.9, 11.5)
    ..lineTo(30.1, 11.5)
    ..lineTo(12.3, 24.6)
    ..close();

  Path _eye() => Path()
    ..moveTo(2, 17)
    ..relativeQuadraticBezierTo(15, -13, 30, 0)
    ..relativeQuadraticBezierTo(-15, 13, -30, 0)
    ..close();

  Path _horn() => Path()
    ..moveTo(5, 28)
    ..relativeQuadraticBezierTo(0, -14, 9, -16)
    ..relativeLineTo(-4, 10)
    ..relativeQuadraticBezierTo(4, 3, 7, 3)
    ..relativeQuadraticBezierTo(3, 0, 7, -3)
    ..relativeLineTo(-4, -10)
    ..relativeQuadraticBezierTo(9, 2, 9, 16)
    ..relativeQuadraticBezierTo(-7, 3, -12, 3)
    ..relativeQuadraticBezierTo(-5, 0, -12, -3)
    ..close();

  Path _goat() => Path()
    ..moveTo(8, 3)
    ..relativeCubicTo(-4, 4, -2, 9, 3, 11)
    ..relativeLineTo(1, 8)
    ..relativeLineTo(5, 5)
    ..relativeLineTo(5, -5)
    ..relativeLineTo(1, -8)
    ..relativeCubicTo(5, -2, 7, -7, 3, -11)
    ..relativeCubicTo(-2, 3, -5, 4, -7, 4)
    ..relativeLineTo(-2, -2)
    ..relativeLineTo(-2, 2)
    ..relativeCubicTo(-2, 0, -5, -1, -7, -4)
    ..close();

  Path _gate() => Path()
    ..moveTo(8, 30)
    ..lineTo(8, 14)
    ..relativeArcToPoint(const Offset(18, 0), radius: const Radius.circular(9))
    ..relativeLineTo(0, 16)
    ..relativeLineTo(-4, 0)
    ..lineTo(22, 14)
    ..relativeArcToPoint(const Offset(-10, 0),
        radius: const Radius.circular(5), clockwise: false)
    ..relativeLineTo(0, 16)
    ..close();

  @override
  bool shouldRepaint(_EmblemPainter oldDelegate) =>
      oldDelegate.emblem != emblem || oldDelegate.color != color;
}

class _SkullPainter extends CustomPainter {
  const _SkullPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 10, size.height / 10);
    final path = Path()
      ..moveTo(5, 0)
      ..relativeArcToPoint(const Offset(4.4, 4.4), radius: const Radius.circular(4.4))
      ..relativeCubicTo(0, 1.4, -0.6, 2.4, -1.6, 3.1)
      ..lineTo(7.8, 9.4)
      ..lineTo(2.2, 9.4)
      ..lineTo(2.2, 7.5)
      ..arcToPoint(const Offset(5, 0), radius: const Radius.circular(4.4))
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkullPainter oldDelegate) => oldDelegate.color != color;
}

class _SealPainter extends CustomPainter {
  const _SealPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color;
    canvas.drawCircle(const Offset(12, 12), 10, paint);
    final star = Path()
      ..moveTo(12, 3)
      ..lineTo(15.6, 17.6)
      ..lineTo(3.5, 8.4)
      ..lineTo(20.5, 8.4)
      ..lineTo(8.4, 17.6)
      ..close();
    canvas.drawPath(star, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SealPainter oldDelegate) => oldDelegate.color != color;
}
