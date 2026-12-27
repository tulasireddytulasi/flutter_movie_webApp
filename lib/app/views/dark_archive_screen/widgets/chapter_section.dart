import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/arch_card.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/emblem_painter.dart';

/// One chapter of the archive: emblem + roman-numeral header with the
/// dotted vine divider, a lore line, and the horizontal row of file cards.
class ChapterSection extends StatelessWidget {
  const ChapterSection({super.key, required this.chapter});

  final ArchiveChapter chapter;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EmblemIcon(emblem: chapter.emblem, color: ArchiveColors.crimson, size: 36),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'CHAPTER ${chapter.roman} · ',
                      style: ArchiveFonts.mono(
                        fontSize: 9,
                        letterSpacing: 3,
                        color: ArchiveColors.boneDim,
                      ),
                      children: [
                        TextSpan(
                          text: chapter.latin,
                          style: TextStyle(
                            color: ArchiveColors.bone.withValues(alpha: 0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chapter.title,
                    style: ArchiveFonts.serif(
                      fontSize: narrow ? 16 : 21,
                      letterSpacing: narrow ? 3 : 5,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              if (!narrow) const Expanded(child: _Vine()),
              if (narrow) const Spacer(),
              const SizedBox(width: 16),
              Text(
                chapter.count,
                style: ArchiveFonts.mono(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: ArchiveColors.boneDim,
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: narrow ? 0 : 52, top: 6, bottom: 20),
            child: Text(
              chapter.lore,
              style: ArchiveFonts.mono(
                fontSize: 10,
                letterSpacing: 1,
                color: ArchiveColors.bone.withValues(alpha: 0.25),
              ),
            ),
          ),
          SizedBox(
            height: 152 / (2 / 3.1) + 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chapter.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, index) => ArchiveCard(
                title: chapter.items[index],
                index: index,
                latin: chapter.latin,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dotted vine that fills the header between title and count: a dashed
/// hairline with a faint dot hovering over each gap.
class _Vine extends StatelessWidget {
  const _Vine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 14, child: CustomPaint(painter: _VinePainter(), size: Size(double.infinity, 14)));
  }
}

class _VinePainter extends CustomPainter {
  const _VinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dashPaint = Paint()..color = ArchiveColors.boneFaint;
    final dotPaint = Paint()..color = ArchiveColors.boneFaint;
    // repeating-linear-gradient: 10px dash, 8px gap along the midline.
    for (double x = 0; x < size.width; x += 18) {
      canvas.drawRect(Rect.fromLTWH(x, size.height / 2, 10, 1), dashPaint);
    }
    // radial-gradient dots staggered above the line every 14px.
    for (double x = 6; x < size.width; x += 14) {
      canvas.drawCircle(Offset(x, size.height / 2 - 3), 1.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_VinePainter oldDelegate) => false;
}
