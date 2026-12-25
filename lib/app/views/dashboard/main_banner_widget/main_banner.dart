import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/utils/navigation/navigation.dart';
import 'package:moviewebapp/app/models/movie_banner_model.dart';
import 'package:moviewebapp/app/providers/movies_provider.dart';
import 'package:moviewebapp/app/views/celeb_preview_screen/widgets/preview_thumbnail_strip.dart';
import 'package:provider/provider.dart';

class MainBanner extends StatefulWidget {
  const MainBanner({super.key});

  @override
  State<MainBanner> createState() => _MainBannerState();
}

class _MainBannerState extends State<MainBanner> with SingleTickerProviderStateMixin {
  late final MoviesProvider _moviesProvider;
  late final ValueNotifier<Future<List<MoviesList>>> _movies;
  final _selected = ValueNotifier<int>(0);
  final _pages = PageController();
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  String? _preloaded;

  @override
  void initState() {
    super.initState();
    _moviesProvider = context.read<MoviesProvider>();
    _movies = ValueNotifier(_moviesProvider.fetchFeaturedBanners()); // popular upcoming

    /// Create an animation controller
    _controller = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);

    /// Create a Tween for the scale animation
    _scaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _movies.dispose();
    _selected.dispose();
    _pages.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _retry() {
    _selected.value = 0;
    _preloaded = null;
    _movies.value = _moviesProvider.fetchFeaturedBanners(refresh: true);
  }

  void _select(int index, int count) {
    if (!_pages.hasClients || count < 2) return;
    final target = (index % count + count) % count;
    final current = _pages.page?.round() ?? _selected.value;
    if (target == current) return;
    if (MediaQuery.disableAnimationsOf(context) || (target - current).abs() > 1) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(target, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
    }
  }

  void _preloadNext(List<MoviesList> movies, bool wide) {
    if (movies.length < 2) return;
    final next = movies[(_selected.value + 1) % movies.length];
    final key = '${next.id}:$wide';
    if (_preloaded == key) return;
    _preloaded = key;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final path = wide ? next.backDrop : next.poster;
      if (path != null && path.isNotEmpty) {
        final url = (wide ? ApiConstants.movieImageBaseUrlw1280 : ApiConstants.movieImageBaseUrlw500) + path;
        precacheImage(CachedNetworkImageProvider(url), context, onError: (_, _) {});
      }
      // Load the next movie's details before the user swipes to it.
      final media = await _moviesProvider.fetchBannerMedia(next.id!);
      if (!mounted || media.logo.isEmpty) return;
      // Keep the next logo image ready to show.
      await precacheImage(
        CachedNetworkImageProvider(ApiConstants.movieImageBaseUrlw500 + media.logo),
        context,
        onError: (_, _) {},
      );
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final wide = width >= 600;
      final desktop = width >= 1000;
      final height = wide ? (width * 9 / 21).clamp(360.0, 640.0) : 560.0;
      return ValueListenableBuilder<Future<List<MoviesList>>>(
        valueListenable: _movies,
        builder: (context, future, child) => FutureBuilder<List<MoviesList>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return SizedBox(
                height: height,
                child: const Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return _BannerStatus(height: height, message: 'Unable to load featured movies.', onRetry: _retry);
            }
            final movies = snapshot.data ?? const <MoviesList>[];
            if (movies.isEmpty) {
              return _BannerStatus(height: height, message: 'No featured movies yet.', onRetry: _retry);
            }
            _preloadNext(movies, wide);
            final controls = _BannerNavigation(
              movies: movies,
              selected: _selected,
              desktop: desktop,
              onSelected: (index) => _select(index, movies.length),
            );
            return FocusableActionDetector(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.arrowLeft): _ChangeBannerIntent(-1),
                SingleActivator(LogicalKeyboardKey.arrowRight): _ChangeBannerIntent(1),
              },
              actions: {
                _ChangeBannerIntent: CallbackAction<_ChangeBannerIntent>(
                  onInvoke: (intent) {
                    _select(_selected.value + intent.delta, movies.length);
                    return null;
                  },
                ),
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: height,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          key: ObjectKey(movies),
                          controller: _pages,
                          itemCount: movies.length,
                          onPageChanged: (index) {
                            _selected.value = index;
                            _preloadNext(movies, wide);
                            if (!MediaQuery.disableAnimationsOf(context)) {
                              _controller.forward(from: 0);
                            }
                          },
                          itemBuilder: (context, index) => _BannerBackdrop(movie: movies[index], wide: wide),
                        ),
                        Positioned(
                          left: desktop ? 50 : 24,
                          right: desktop ? width * 0.48 : 24,
                          bottom: desktop ? 40 : 24,
                          child: ValueListenableBuilder<int>(
                            valueListenable: _selected,
                            builder: (context, selected, child) => _BannerDetails(
                              key: ValueKey(movies[selected].id),
                              movie: movies[selected],
                              scale: _scaleAnimation,
                              compact: !desktop,
                            ),
                          ),
                        ),
                        if (desktop && movies.length > 1)
                          Positioned(bottom: 32, right: 32, width: (width * 0.35).clamp(240.0, 360.0), child: controls),
                      ],
                    ),
                  ),
                  if (!desktop && movies.length > 1)
                    Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 20), child: controls),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

class _ChangeBannerIntent extends Intent {
  const _ChangeBannerIntent(this.delta);

  final int delta;
}

class _BannerBackdrop extends StatelessWidget {
  const _BannerBackdrop({required this.movie, required this.wide});

  final MoviesList movie;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final path = wide ? movie.backDrop : movie.poster;
    final fallback = wide ? movie.poster : movie.backDrop;
    final image = path?.isNotEmpty == true ? path! : fallback ?? '';
    return Stack(
      fit: StackFit.expand,
      children: [
        if (image.isNotEmpty)
          CachedNetworkImage(
            imageUrl: (wide ? ApiConstants.movieImageBaseUrlw1280 : ApiConstants.movieImageBaseUrlw500) + image,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            placeholder: (_, _) => const ColoredBox(color: Color(0xFF1D1C1C)),
            errorWidget: (_, _, _) => const ColoredBox(
              color: Color(0xFF1D1C1C),
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.1),
                  Colors.black.withValues(alpha: 0.2),
                  Colors.black.withValues(alpha: 0.8),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
                stops: const [0, 0.35, 0.85, 1],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerDetails extends StatelessWidget {
  const _BannerDetails({super.key, required this.movie, required this.scale, required this.compact});

  final MoviesList movie;
  final Animation<double> scale;
  final bool compact;

  @override
  Widget build(BuildContext context) => FutureBuilder<({String logo, String trailer})>(
    future: context.read<MoviesProvider>().fetchBannerMedia(movie.id!),
    // Show saved data right away instead of briefly showing a loading state.
    initialData: context.read<MoviesProvider>().cachedBannerMedia(movie.id!),
    builder: (context, snapshot) {
      final loading = snapshot.data == null;
      final logo = snapshot.data?.logo ?? '';
      final trailer = snapshot.data?.trailer ?? '';
      final title = Text(
        movie.title ?? '',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: MediaQuery.disableAnimationsOf(context) ? const AlwaysStoppedAnimation(1.0) : scale,
            alignment: Alignment.bottomLeft,
            // Keep the logo area the same size while the image loads.
            child: SizedBox(
              height: compact ? 64 : 90,
              width: compact ? 180 : 240,
              child: loading
                  ? const SizedBox.expand()
                  : logo.isEmpty
                  ? Align(alignment: Alignment.centerLeft, child: title)
                  : CachedNetworkImage(
                      imageUrl: ApiConstants.movieImageBaseUrlw500 + logo,
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.contain,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      // Leave the space blank instead of flashing the movie title.
                      placeholder: (_, _) => const SizedBox.expand(),
                      errorWidget: (_, _, _) => Align(alignment: Alignment.centerLeft, child: title),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            movie.description ?? '',
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white, height: 1.5),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              // Fixed button sizes stop More Info from moving while the trailer loads.
              Tooltip(
                message: loading ? 'Loading trailer' : trailer.isEmpty ? 'No trailer available' : 'Play trailer',
                child: SizedBox(
                  width: 112,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: trailer.isEmpty
                        ? null
                        : () => Navigation().youTubeScreen(context: context, youTubeVideoKey: trailer),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: loading ? Theme.of(context).colorScheme.primary : Colors.white24,
                      disabledForegroundColor: loading ? Colors.white : Colors.white60,
                    ),
                    icon: SizedBox(
                      width: 18,
                      height: 18,
                      child: loading
                          ? const CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white)
                          : const Icon(Icons.play_arrow, size: 18),
                    ),
                    label: const Text('Play', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => Navigation().navigateToMoviesInfoPage(
                    context: context,
                    movieId: movie.id!,
                    screenWidth: MediaQuery.sizeOf(context).width,
                    title: movie.title ?? 'Movie',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: Colors.black.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('More Info', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _BannerNavigation extends StatelessWidget {
  const _BannerNavigation({
    required this.movies,
    required this.selected,
    required this.desktop,
    required this.onSelected,
  });

  final List<MoviesList> movies;
  final ValueNotifier<int> selected;
  final bool desktop;
  final ValueChanged<int> onSelected;

  Widget _arrow(BuildContext context, int delta) => IconButton.filledTonal(
    tooltip: delta < 0 ? 'Previous featured movie' : 'Next featured movie',
    onPressed: () => onSelected(selected.value + delta),
    style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: 0.6), foregroundColor: Colors.white),
    icon: Icon(delta < 0 ? Icons.chevron_left : Icons.chevron_right),
  );

  @override
  Widget build(BuildContext context) {
    final strip = PreviewThumbnailStrip(
      imageUrls: movies
          .map((movie) => (movie.poster?.isNotEmpty == true ? ApiConstants.movieImageBaseUrlw185 + movie.poster! : ''))
          .toList(growable: false),
      selectedIndex: selected,
      selectedBorderColor: Theme.of(context).colorScheme.primary,
      thumbnailWidth: desktop ? null : 48,
      thumbnailAspectRatio: desktop ? 1 : 2 / 3,
      centerSelected: desktop,
      onSelected: onSelected,
    );
    final count = ValueListenableBuilder<int>(
      valueListenable: selected,
      builder: (context, index, child) => Text(
        '${(index + 1).toString().padLeft(2, '0')} / ${movies.length.toString().padLeft(2, '0')}',
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: desktop ? Colors.white : Theme.of(context).colorScheme.onSurface),
      ),
    );
    if (MediaQuery.sizeOf(context).width < 600) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _arrow(context, -1),
            const SizedBox(width: 12),
            count,
            const SizedBox(width: 12),
            _arrow(context, 1),
          ],
        ),
      );
    }
    if (!desktop) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 372),
          child: Row(
            children: [
              _arrow(context, -1),
              const SizedBox(width: 8),
              Expanded(child: strip),
              const SizedBox(width: 8),
              _arrow(context, 1),
            ],
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _arrow(context, -1),
            const SizedBox(width: 8),
            count,
            const SizedBox(width: 8),
            _arrow(context, 1),
          ],
        ),
        const SizedBox(height: 10),
        strip,
      ],
    );
  }
}

class _BannerStatus extends StatelessWidget {
  const _BannerStatus({required this.height, required this.message, required this.onRetry});

  final double height;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.movie_outlined, size: 36),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ],
      ),
    ),
  );
}
