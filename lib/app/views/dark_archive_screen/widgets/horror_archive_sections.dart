import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/responses/appwrite_movies_service.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/core/utils/navigation/navigation.dart';
import 'package:moviewebapp/app/models/get_movies_model.dart';
import 'package:moviewebapp/app/providers/dashboard_provider.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:provider/provider.dart';

const _surface = Color(0xFF0D080B);
const _border = Color(0x18FFFFFF);

class HorrorArchiveSections extends StatefulWidget {
  const HorrorArchiveSections({super.key});

  @override
  State<HorrorArchiveSections> createState() => _HorrorArchiveSectionsState();
}

class _HorrorArchiveSectionsState extends State<HorrorArchiveSections> {
  late Future<List<Movies>> _movies;

  @override
  void initState() {
    super.initState();
    _movies = _fetch();
  }

  Future<List<Movies>> _fetch() => context.read<DashBoardProvider>().getMoviesByGenre(
    AppwriteMoviesService.horrorGenreId,
    includeOverview: true,
    includeBackdrop: true,
    includeLogo: true,
  );

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionHeading('FEATURED DOUBLE-FEATURE', subtitle: 'VAULT PICK · 01'),
              const _FeaturedMovieLoader(),
              const SizedBox(height: 64),
              FutureBuilder<List<Movies>>(
                future: _movies,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator(color: ArchiveColors.crimson)),
                    );
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        Text('Unable to load the horror archive.', style: ArchiveFonts.mono()),
                        TextButton(onPressed: () => setState(() => _movies = _fetch()), child: const Text('RETRY')),
                      ],
                    );
                  }
                  final seen = <int>{};
                  final movies = (snapshot.data ?? <Movies>[])
                      .where(
                        (movie) => movie.id != null && (movie.title?.trim().isNotEmpty ?? false) && seen.add(movie.id!),
                      )
                      .toList();
                  if (movies.isEmpty) {
                    return Text('No horror movies are available yet.', style: ArchiveFonts.mono());
                  }
                  final vault = movies.skip(1).take(6).toList();
                  final watchlist = movies.skip(7).take(3).toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionHeading(
                        'THE ARCHIVE VAULT',
                        subtitle: '${vault.length.toString().padLeft(2, '0')} ENTRIES SHOWN',
                      ),
                      if (vault.isEmpty)
                        Text(
                          'More archive entries coming soon.',
                          style: ArchiveFonts.mono(color: ArchiveColors.boneDim),
                        )
                      else
                        _VaultGrid(movies: vault),
                      const SizedBox(height: 68),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: _border),
                            bottom: BorderSide(color: _border),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _SectionHeading('3 AM WATCHLIST · MOVIES THAT STAY WITH YOU'),
                            if (watchlist.isEmpty)
                              Text(
                                'More watchlist entries coming soon.',
                                style: ArchiveFonts.mono(color: ArchiveColors.boneDim),
                              )
                            else
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  if (constraints.maxWidth < 900) {
                                    return Column(
                                      children: [
                                        for (final movie in watchlist)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 16),
                                            child: AspectRatio(
                                              aspectRatio: 16 / 9,
                                              child: _MovieTile(movie: movie, compact: true),
                                            ),
                                          ),
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      for (var i = 0; i < watchlist.length; i++) ...[
                                        if (i > 0) const SizedBox(width: 16),
                                        Expanded(
                                          child: AspectRatio(
                                            aspectRatio: 16 / 9,
                                            child: _MovieTile(movie: watchlist[i], compact: true),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedMovieLoader extends StatefulWidget {
  const _FeaturedMovieLoader();

  @override
  State<_FeaturedMovieLoader> createState() => _FeaturedMovieLoaderState();
}

class _FeaturedMovieLoaderState extends State<_FeaturedMovieLoader> {
  late Future<Map<String, dynamic>> _details = _fetch();

  Future<Map<String, dynamic>> _fetch() => AppwriteService().fetchMovieById('1423191');

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _details,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 280,
          child: Center(child: CircularProgressIndicator(color: ArchiveColors.crimson)),
        );
      }
      final data = snapshot.data;
      if (snapshot.hasError || data == null) {
        return Column(
          children: [
            Text('Unable to load the featured movie.', style: ArchiveFonts.mono()),
            TextButton(onPressed: () => setState(() => _details = _fetch()), child: const Text('RETRY')),
          ],
        );
      }
      final movie = Movies.fromJson({...data, 'id': 1423191});
      final runtime = (data['runtime'] as num?)?.toInt();
      return _FeaturedMovie(movie: movie, runtime: runtime);
    },
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, {this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.only(bottom: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _border)),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 20,
      runSpacing: 10,
      children: [
        Text(title, style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 3, color: ArchiveColors.crimson)),
        if (subtitle != null)
          Text(subtitle!, style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 2, color: ArchiveColors.boneDim)),
      ],
    ),
  );
}

void _openMovie(BuildContext context, Movies movie) => Navigation().navigateToMoviesInfoPage(
  context: context,
  movieId: movie.id.toString(),
  screenWidth: MediaQuery.sizeOf(context).width,
  title: movie.title ?? 'movie',
);

String _year(Movies movie) => movie.releaseDate?.year.toString() ?? 'YEAR UNKNOWN';

class _Overview extends StatelessWidget {
  const _Overview(this.movie);

  final Movies movie;

  @override
  Widget build(BuildContext context) => Text(
    movie.overview?.trim().isNotEmpty == true ? movie.overview!.trim() : 'Overview unavailable.',
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
    style: ArchiveFonts.mono(
      fontSize: 11,
      letterSpacing: 0.3,
      height: 1.8,
      color: ArchiveColors.bone.withValues(alpha: 0.65),
    ),
  );
}

class _MovieTitle extends StatelessWidget {
  const _MovieTitle({required this.movie, this.featured = false, this.compact = false});

  final Movies movie;
  final bool featured;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(
      (movie.title ?? '').toUpperCase(),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: ArchiveFonts.serif(
        fontSize: featured
            ? 28
            : compact
            ? 13
            : 16,
        letterSpacing: featured ? 4 : 2,
        fontWeight: featured ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    final logo = movie.logo?.trim();
    if (logo == null || logo.isEmpty) return fallback;
    final url = Uri.tryParse(logo)?.hasScheme == true ? logo : '${ApiConstants.movieImageBaseUrlw500}$logo';
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: featured
              ? 280
              : compact
              ? 200
              : 140,
          maxHeight: featured
              ? 90
              : compact
              ? 55
              : 40,
        ),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          semanticLabel: movie.title,
          errorBuilder: (_, error, stackTrace) => fallback,
        ),
      ),
    );
  }
}

class _MovieImage extends StatelessWidget {
  const _MovieImage({required this.movie, this.portrait = false});

  final Movies movie;
  final bool portrait;

  @override
  Widget build(BuildContext context) {
    final preferred = portrait ? movie.posterPath : movie.backdropPath;
    final alternate = portrait ? movie.backdropPath : movie.posterPath;
    final path = preferred?.isNotEmpty == true ? preferred : alternate;
    final placeholder = ColoredBox(
      color: _surface,
      child: Center(child: Icon(Icons.local_movies_outlined, color: ArchiveColors.boneDim, size: 32)),
    );
    if (path == null || path.isEmpty) return placeholder;
    final url = Uri.tryParse(path)?.hasScheme == true
        ? path
        : '${portrait ? ApiConstants.movieImageBaseUrlw500 : ApiConstants.movieImageBaseUrlw1280}$path';
    return Image.network(
      url,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, error, stackTrace) => placeholder,
    );
  }
}

class _FeaturedMovie extends StatefulWidget {
  const _FeaturedMovie({required this.movie, this.runtime});

  final Movies movie;
  final int? runtime;

  @override
  State<_FeaturedMovie> createState() => _FeaturedMovieState();
}

class _FeaturedMovieState extends State<_FeaturedMovie> {
  bool _hover = false;
  Movies get movie => widget.movie;
  int? get runtime => widget.runtime;

  @override
  Widget build(BuildContext context) {
    final media = AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: AnimatedScale(
              scale: _hover ? 1.045 : 1,
              duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 550),
              curve: Curves.easeOutCubic,
              child: _MovieImage(movie: movie),
            ),
          ),
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              color: const Color(0xCC070406),
              child: Text('FILE 001 · ${_year(movie)}', style: ArchiveFonts.mono(fontSize: 9, letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
    final details = Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'FROM THE HORROR ARCHIVE',
            style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 3, color: ArchiveColors.crimson),
          ),
          const SizedBox(height: 12),
          _MovieTitle(movie: movie, featured: true),
          const SizedBox(height: 14),
          Text(
            [_year(movie), if (runtime != null && runtime! > 0) '$runtime MIN', 'HORROR'].join(' · '),
            style: ArchiveFonts.mono(color: ArchiveColors.boneDim, letterSpacing: 2),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ArchiveColors.crimson.withValues(alpha: 0.12),
              border: Border.all(color: ArchiveColors.crimson.withValues(alpha: 0.55)),
            ),
            child: Text(
              'BODY HORROR · EXTREME VIOLENCE',
              style: ArchiveFonts.mono(fontSize: 9, letterSpacing: 2, color: const Color(0xFFFFB3AA)),
            ),
          ),
          const SizedBox(height: 20),
          _Overview(movie),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ArchiveColors.crimson,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            ),
            onPressed: () => _openMovie(context, movie),
            child: Text('OPEN FILE ▷', style: ArchiveFonts.mono(fontSize: 10, letterSpacing: 2, color: Colors.white)),
          ),
        ],
      ),
    );
    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 250),
          color: _surface,
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: _hover ? ArchiveColors.crimson : _border, width: 2),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 900
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [media, details])
                : Row(
                    children: [
                      Expanded(flex: 165, child: media),
                      Expanded(flex: 100, child: details),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _VaultGrid extends StatelessWidget {
  const _VaultGrid({required this.movies});

  final List<Movies> movies;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < 600
          ? 1
          : constraints.maxWidth < 1000
          ? 2
          : 3;
      final unit = (constraints.maxWidth - (columns - 1) * 14) / columns;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (var i = 0; i < movies.length; i++)
            SizedBox(
              width: unit,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _MovieTile(movie: movies[i]),
              ),
            ),
        ],
      );
    },
  );
}

class _MovieTile extends StatefulWidget {
  const _MovieTile({required this.movie, this.compact = false});

  final Movies movie;
  final bool compact;

  @override
  State<_MovieTile> createState() => _MovieTileState();
}

class _MovieTileState extends State<_MovieTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final image = AnimatedScale(
      scale: _hover ? 1.045 : 1,
      duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 550),
      curve: Curves.easeOutCubic,
      child: _MovieImage(movie: widget.movie, portrait: false),
    );
    final reveal = _hover || MediaQuery.sizeOf(context).width < 960;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final revealDuration = Duration(milliseconds: reducedMotion ? 0 : 350);
    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        cursor: SystemMouseCursors.click,
        child: Semantics(
          button: true,
          label: '${widget.movie.title}, ${_year(widget.movie)}',
          child: Material(
            color: _surface,
            child: InkWell(
              onTap: () => _openMovie(context, widget.movie),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: _hover ? ArchiveColors.crimson : _border)),
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      image,
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x66070406), Color(0xF5070406)],
                            stops: [0, 0.45, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: _MovieTitle(movie: widget.movie, compact: widget.compact),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _year(widget.movie),
                                  style: ArchiveFonts.mono(fontSize: 10, color: ArchiveColors.boneDim),
                                ),
                              ],
                            ),
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: reveal ? 1 : 0),
                              duration: revealDuration,
                              curve: Curves.easeInOutCubic,
                              child: Padding(padding: const EdgeInsets.only(top: 8), child: _Overview(widget.movie)),
                              builder: (context, value, child) => ClipRect(
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  heightFactor: value,
                                  child: Opacity(opacity: value, child: child),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: Duration(milliseconds: reducedMotion ? 0 : 250),
                            decoration: BoxDecoration(
                              border: Border.all(color: _hover ? ArchiveColors.crimson : _border, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
