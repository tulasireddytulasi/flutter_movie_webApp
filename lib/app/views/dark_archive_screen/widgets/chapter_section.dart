import 'package:flutter/material.dart';
import 'package:moviewebapp/app/models/get_movies_model.dart';
import 'package:moviewebapp/app/providers/dashboard_provider.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/arch_card.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/emblem_painter.dart';
import 'package:provider/provider.dart';

/// One chapter of the archive: emblem + roman-numeral header with the
/// dotted vine divider, a lore line, and the horizontal row of file cards.
/// Chapters with a [ArchiveChapter.genreId] fill the row with live movies
/// from Appwrite — the same call the dashboard's "Latest Horror Movies"
/// section makes; the rest show the mockup's static titles.
class ChapterSection extends StatefulWidget {
  const ChapterSection({super.key, required this.chapter});

  final ArchiveChapter chapter;

  @override
  State<ChapterSection> createState() => _ChapterSectionState();
}

class _ChapterSectionState extends State<ChapterSection> {
  late final Future<List<Movies>>? _moviesFuture;

  @override
  void initState() {
    super.initState();
    final genreId = widget.chapter.genreId;
    _moviesFuture = genreId == null ? null : context.read<DashBoardProvider>().getMoviesByGenre(genreId);
  }

  @override
  Widget build(BuildContext context) {
    final chapter = widget.chapter;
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
                      style: ArchiveFonts.mono(fontSize: 9, letterSpacing: 3, color: ArchiveColors.boneDim),
                      children: [
                        TextSpan(
                          text: chapter.latin,
                          style: TextStyle(color: ArchiveColors.bone.withValues(alpha: 0.3)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chapter.title,
                    style: ArchiveFonts.serif(fontSize: narrow ? 16 : 21, letterSpacing: narrow ? 3 : 5),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              if (!narrow) const Expanded(child: _Vine()),
              if (narrow) const Spacer(),
              const SizedBox(width: 16),
              Text(
                chapter.count,
                style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 2, color: ArchiveColors.boneDim),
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
          SizedBox(height: 152 / (2 / 3.1) + 62, child: _buildRow()),
        ],
      ),
    );
  }

  Widget _buildRow() {
    final future = _moviesFuture;
    if (future == null) return _staticRow();
    return FutureBuilder<List<Movies>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return _skeletonRow();
        final movies = (snapshot.data ?? const <Movies>[])
            .where((m) => m.title != null && m.title!.isNotEmpty)
            .toList();
        if (movies.isEmpty) return _staticRow();
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: movies.length,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (context, index) => ArchiveCard(
            title: movies[index].title!.toUpperCase(),
            index: index,
            latin: widget.chapter.latin,
            posterPath: movies[index].posterPath,
            movieId: movies[index].id,
          ),
        );
      },
    );
  }

  Widget _staticRow() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: widget.chapter.items.length,
      separatorBuilder: (_, __) => const SizedBox(width: 16),
      itemBuilder: (context, index) =>
          ArchiveCard(title: widget.chapter.items[index], index: index, latin: widget.chapter.latin),
    );
  }

  /// Empty arch frames while the genre page loads.
  Widget _skeletonRow() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(width: 16),
      itemBuilder: (_, __) => const SizedBox(width: 152, child: ArchFrame(width: 152, label: '')),
    );
  }
}

/// The dotted vine that fills the header between title and count: a dashed
/// hairline with a faint dot hovering over each gap.
class _Vine extends StatelessWidget {
  const _Vine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 14,
      child: CustomPaint(painter: _VinePainter(), size: Size(double.infinity, 14)),
    );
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
