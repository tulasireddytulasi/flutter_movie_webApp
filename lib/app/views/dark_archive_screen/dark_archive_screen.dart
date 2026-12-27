import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/archive_app_bar.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/archive_hero.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/candle_row.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/chapter_section.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/damned_banner.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/embers_layer.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/featured_dossier.dart';

/// The Dark Archive screen — Flutter port of the `dark_archive_v6.html`
/// mockup ("CASTELLANUM · INFERNUM"): v3's moonlit castle over v5's
/// hellglow, ten chapters of file cards, and the sealed Entry 666.
class DarkArchiveScreen extends StatelessWidget {
  const DarkArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArchiveColors.bg,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: ArchiveAppBar(
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
              ),
              const SliverToBoxAdapter(child: ArchiveHero()),
              SliverToBoxAdapter(
                child: _page(const Column(children: [CandleRow(), FeaturedDossier()])),
              ),
              // Chapters build lazily — pushing this route only pays for the
              // sections actually on screen.
              SliverList.builder(
                itemCount: archiveChapters.length,
                itemBuilder: (context, index) =>
                    _page(ChapterSection(chapter: archiveChapters[index])),
              ),
              SliverToBoxAdapter(
                child: _page(const Column(children: [
                  DamnedBanner(),
                  _ArchiveFooter(),
                  SizedBox(height: 100),
                ])),
              ),
            ],
          ),
          // Embers rise over everything, like the mockup's fixed layer.
          const Positioned.fill(child: EmbersLayer()),
        ],
      ),
    );
  }
}

/// Centers a section in the mockup's 1220px page column with its 24px gutters.
Widget _page(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1220),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: child,
        ),
      ),
    );

/// `— FINIT INCIPIT —`
class _ArchiveFooter extends StatelessWidget {
  const _ArchiveFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 120, height: 1, color: ArchiveColors.boneFaint),
          const SizedBox(width: 14),
          Text(
            'FINIT INCIPIT',
            style: ArchiveFonts.mono(
              fontSize: 10,
              letterSpacing: 4,
              color: ArchiveColors.boneDim,
            ),
          ),
          const SizedBox(width: 14),
          Container(width: 120, height: 1, color: ArchiveColors.boneFaint),
        ],
      ),
    );
  }
}
