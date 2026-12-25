import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/models/get_movies_model.dart';
import 'package:moviewebapp/app/models/movie_banner_model.dart';
import 'package:moviewebapp/app/models/movie_logos_and_posters_model.dart';
import 'package:moviewebapp/app/models/youtube_video_model.dart';
import 'package:moviewebapp/app/core/responses/movie_apis.dart';

typedef MoviesPage = ({List<Movies> movies, String? nextCursor});

class MoviesProvider extends ChangeNotifier {
  MoviesProvider({AppwriteService? appwriteService}) : _appwriteService = appwriteService ?? AppwriteService();

  final AppwriteService _appwriteService;
  // Reuse the same request when a movie is shown again.
  final Map<String, Future<({String logo, String trailer})>> _bannerMedia = {};
  // Keep loaded data ready so the banner does not flash a loading state.
  final Map<String, ({String logo, String trailer})> _resolvedBannerMedia = {};

  ({String logo, String trailer})? cachedBannerMedia(String movieId) => _resolvedBannerMedia[movieId];

  Future<List<MoviesList>> fetchFeaturedBanners({bool refresh = false}) async {
    final rows = await _appwriteService.fetchFeaturedMovies(refresh: refresh);
    return rows
        .map(
          (row) => MoviesList(
            id: row[r'$id'].toString(),
            title: row['title'] as String? ?? '',
            description: row['overview'] as String? ?? '',
            poster: row['poster_path'] as String? ?? '',
            backDrop: row['backdrop_path'] as String? ?? '',
          ),
        )
        .toList(growable: false);
  }

  Future<({String logo, String trailer})> fetchBannerMedia(String movieId) =>
      _bannerMedia.putIfAbsent(movieId, () async {
        var logo = '';
        var trailer = '';
        await Future.wait([
          (() async {
            try {
              final result = await getMovieLogosAPI(movieId: movieId);
              logo = result.logos?.where((item) => item.iso6391 == 'en').firstOrNull?.filePath ?? '';
            } catch (error, stack) {
              log('Banner logo unavailable', error: error, stackTrace: stack);
            }
          })(),
          (() async {
            try {
              final result = await getMovieVideosAPI(movieId: movieId);
              final trailers = result.results?.where((item) => item.type == 'Trailer' && item.site == 'YouTube');
              trailer =
                  trailers?.where((item) => item.official == true).firstOrNull?.key ?? trailers?.firstOrNull?.key ?? '';
            } catch (error, stack) {
              log('Banner trailer unavailable', error: error, stackTrace: stack);
            }
          })(),
        ]);
        final media = (logo: logo, trailer: trailer);
        _resolvedBannerMedia[movieId] = media;
        return media;
      });

  MoviesModel _getPopularMoviesModel = MoviesModel();

  MoviesModel get getPopularMoviesModel => _getPopularMoviesModel;

  MovieLogosAndPostersModel _movieLogosAndPostersModel = MovieLogosAndPostersModel();

  MovieLogosAndPostersModel get movieLogosAndPostersModel => _movieLogosAndPostersModel;

  YouTubeVideosModel _youTubeVideosModel = YouTubeVideosModel();

  YouTubeVideosModel get youTubeVideosModel => _youTubeVideosModel;

  String _movieLogo = "";

  String get movieLogo => _movieLogo;

  final List<String> _title = [];

  List<String> get title => _title;

  final List<String> _movieId = [];

  List<String> get movieId => _movieId;

  final List<String> _img = [];

  List<String> get img => _img;

  final List<String> _date = [];

  List<String> get date => _date;

  final List<String> _similarMovieTitle = [];

  List<String> get similarMovieTitle => _similarMovieTitle;

  final List<String> _similarMovieId = [];

  List<String> get similarMovieId => _similarMovieId;

  final List<String> _similarMoviePosters = [];

  List<String> get similarMoviePosters => _similarMoviePosters;

  MovieBannerModel _movieBannerModel = MovieBannerModel();

  MovieBannerModel get movieBannerModel => _movieBannerModel;

  Future<MoviesPage> fetchMovies({String? cursorAfter}) async {
    try {
      final page = await _appwriteService.fetchMoviesPage(cursorAfter: cursorAfter);
      final movies = <Movies>[];

      for (final row in page.rows) {
        final id = int.tryParse(row[r'$id']?.toString() ?? '');
        if (id == null) continue;

        final releaseDate = row['release_date'];
        movies.add(
          Movies(
            id: id,
            title: row['title'] as String?,
            posterPath: row['poster_path'] as String?,
            releaseDate: releaseDate is String ? DateTime.tryParse(releaseDate) : null,
            popularity: (row['popularity'] as num?)?.toDouble(),
          ),
        );
      }

      return (movies: List<Movies>.unmodifiable(movies), nextCursor: page.nextCursor);
    } catch (error, stackTrace) {
      log('MoviesProvider.fetchMovies failed', error: error, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> getMovieDetails({required int pageNo, required String movieType}) async {
    try {
      await getPopularMoviesAPI(pageNo: pageNo, movieType: movieType);
      final _data = _getPopularMoviesModel.results?.first;
      await getMovieVideos(movieId: _data?.id.toString() ?? "");
      await getMovieLogos(movieId: _data?.id.toString() ?? "");

      String _youTubeKey = "";
      for (var videosData in _youTubeVideosModel.results ?? []) {
        if (videosData.type == "Trailer" && videosData.official!) {
          _youTubeKey = videosData.key ?? "";
          break;
        }
      }

      Map<String, dynamic> _movieData = {
        "moviesList": [
          {
            "id": _data?.id.toString(),
            "title": _data?.title.toString(),
            "description": _data?.overview.toString(),
            "poster": _data?.posterPath.toString(),
            "backDrop": _data?.backdropPath.toString(),
            "logo": _movieLogo,
            "youTubeVideoKey": _youTubeKey,
            "genre": ["drama", "horror"],
          },
        ],
      };
      _movieBannerModel = movieBannerModelFromJson(jsonEncode(_movieData));
    } catch (error, stackTrace) {
      log("getMovieDetails error: $error");
      log("getMovieDetails stackTrace: $stackTrace");
    }

    notifyListeners();
  }

  Future<void> getMovieVideos({required String movieId}) async {
    try {
      _youTubeVideosModel = await getMovieVideosAPI(movieId: movieId);
    } catch (error) {
      log("getMovieVideos error: $error");
    }
  }

  Future<void> getPopularMoviesAPI({required int pageNo, required String movieType}) async {
    _getPopularMoviesModel = await getPopularMoviesList(
      movieType: movieType,
      pageNo: pageNo,
      withOriginalLanguage: "en",
    );
    _getPopularMoviesModel.results?.forEach((element) {
      _title.add(element.title!);
      _date.add(element.releaseDate?.toIso8601String() ?? "0000-00-00");
      _img.add(element.posterPath!);
      _movieId.add(element.id.toString());
    });
  }

  Future<void> getSimilarMoviesAPI({
    required String movieId,
    int? franchiseId,
    String? theme,
    List<String>? genreIds,
  }) async {
    _similarMovieTitle.clear();
    _similarMoviePosters.clear();
    _similarMovieId.clear();
    try {
      final movies = await _appwriteService.fetchSimilarMovies(
        currentMovieId: movieId,
        franchiseId: franchiseId,
        theme: theme,
        genreIds: genreIds ?? const [],
      );
      for (final movie in movies) {
        if (movie.posterPath != null && movie.posterPath!.isNotEmpty) {
          _similarMovieTitle.add(movie.title ?? "");
          _similarMoviePosters.add(movie.posterPath!);
          _similarMovieId.add(movie.id?.toString() ?? "");
        }
      }
    } catch (error) {
      log("_similarMoviePosters error: $error");
    }
    notifyListeners();
  }

  void notify() {
    notifyListeners();
  }

  Future<void> getMovieLogos({required String movieId}) async {
    try {
      _movieLogosAndPostersModel = await getMovieLogosAPI(movieId: movieId);
      _movieLogosAndPostersModel.logos?.forEach((element) {
        if (element.iso6391 != null && element.iso6391?.length != 0 && element.iso6391 == "en") {
          _movieLogo = element.filePath ?? "";
        }
      });
    } catch (error) {
      log("getMovieLogos error: $error");
    }
  }

  Future<List> getMovieData({required String movieId}) async {
    var movieData = await getMovieLogosAPI(movieId: movieId);
    var movieData2 = await getSimilarMoviesListData(movieId: movieId, pageNo: "1", withOriginalLanguage: "en");

    return await Future.wait([movieData, movieData2] as Iterable<Future>);
  }
}
