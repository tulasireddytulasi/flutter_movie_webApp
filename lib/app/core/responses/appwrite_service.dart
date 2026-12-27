import 'package:appwrite/appwrite.dart';
import 'package:moviewebapp/app/core/config/appwrite_config.dart';
import 'package:moviewebapp/app/models/get_movies_model.dart';

typedef AppwriteDataPage = ({List<Map<String, dynamic>> rows, String? nextCursor});

class AppwriteServiceException implements Exception {
  const AppwriteServiceException({required this.operation, required this.message, this.code, this.cause});

  final String operation;
  final String message;
  final int? code;
  final Object? cause;

  @override
  String toString() => 'AppwriteServiceException: $operation failed: $message';
}

class AppwriteService {
  AppwriteService({TablesDB? tables})
    : _tables =
          tables ??
          TablesDB(
            Client()
              ..setEndpoint(AppwriteConfig.endpoint)
              ..setProject(AppwriteConfig.projectId),
          );

  static const int pageSize = 20;

  final TablesDB _tables;
  List<Map<String, dynamic>>? _featuredMoviesCache;
  DateTime? _featuredMoviesCachedAt;

  Future<List<Map<String, dynamic>>> fetchFeaturedMovies({bool refresh = false}) async {
    final cached = _featuredMoviesCache;
    final cachedAt = _featuredMoviesCachedAt;
    if (!refresh &&
        cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < const Duration(minutes: 5)) {
      return cached;
    }
    final result = await _tables.listRows(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.featuredMoviesTableId,
      ttl: refresh ? 0 : 3600,
      queries: [
        Query.orderAsc('position'),
        Query.orderAsc(r'$id'),
        Query.select([
          'position',
          r'movie.$id',
          'movie.title',
          'movie.overview',
          'movie.poster_path',
          'movie.backdrop_path',
        ]),
        Query.limit(100),
      ],
    );
    final movies = <Map<String, dynamic>>[];
    for (final row in result.rows) {
      final movie = row.data['movie'];
      if (movie is Map && (movie[r'$id']?.toString().isNotEmpty ?? false)) {
        movies.add(Map<String, dynamic>.from(movie));
      }
    }
    _featuredMoviesCache = List.unmodifiable(movies);
    _featuredMoviesCachedAt = DateTime.now();
    return _featuredMoviesCache!;
  }

  Future<AppwriteDataPage> fetchPopularPeoplePage({String? cursorAfter, String? department}) async {
    try {
      final result = await _tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.peopleTableId,
        ttl: 3600, // Caches identical query results in Appwrite memory for 1 hour (3600s)
        queries: [
          if (department != null) Query.equal('known_for_department', department),
          Query.orderDesc('popularity'),
          Query.select([r'$id', 'adult', 'gender', 'known_for_department', 'name', 'popularity', 'profile_path']),
          Query.limit(pageSize),
          if (cursorAfter != null) Query.cursorAfter(cursorAfter),
        ],
      );

      return (
        rows: List<Map<String, dynamic>>.unmodifiable(
          result.rows.map((row) => <String, dynamic>{r'$id': row.$id, ...row.data}),
        ),
        nextCursor: result.rows.length < pageSize ? null : result.rows.last.$id,
      );
    } catch (error, stackTrace) {
      _throwRequestError('fetchPopularPeoplePage', error, stackTrace);
    }
  }

  Future<AppwriteDataPage> fetchMoviesPage({String? cursorAfter}) async {
    try {
      final result = await _tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.moviesTableId,
        ttl: 3600, // Caches identical query results in Appwrite memory for 1 hour (3600s)
        queries: [
          Query.orderDesc('release_date'),
          Query.orderDesc('popularity'),
          Query.select([r'$id', 'title', 'poster_path', 'release_date', 'popularity']),
          Query.limit(pageSize),
          if (cursorAfter != null) Query.cursorAfter(cursorAfter),
        ],
      );

      return (
        rows: List<Map<String, dynamic>>.unmodifiable(
          result.rows.map((row) => <String, dynamic>{r'$id': row.$id, ...row.data}),
        ),
        nextCursor: result.rows.length < pageSize ? null : result.rows.last.$id,
      );
    } catch (error, stackTrace) {
      _throwRequestError('fetchMoviesPage', error, stackTrace);
    }
  }

  Future<Map<String, dynamic>> fetchMovieById(String movieId) async {
    try {
      final row = await _tables.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.moviesTableId,
        rowId: movieId,
        queries: [
          Query.select([
            'title',
            'original_title',
            'overview',
            'release_date',
            'runtime',
            'budget',
            'revenue',
            'status',
            'adult',
            'popularity',
            'vote_average',
            'vote_count',
            'poster_path',
            'backdrop_path',
            'logo',
            'language',
            'franchise',
            'theme',
            'genres.\$id',
            'genres.name',
            'cast.\$id',
            'cast.character',
            'cast.order',
            'cast.person.\$id',
            'cast.person.name',
            'cast.person.profile_path',
          ]),
        ],
      );

      return Map<String, dynamic>.unmodifiable({r'$id': row.$id, ...row.data});
    } catch (error, stackTrace) {
      _throwRequestError('fetchMovieById/$movieId', error, stackTrace);
    }
  }

  Future<List<Movies>> fetchSimilarMovies({
    required String currentMovieId,
    int? franchiseId,
    String? theme,
    List<String> genreIds = const [],
    int limit = 15,
  }) async {
    try {
      String? selectedQuery;

      if (franchiseId != null) {
        selectedQuery = Query.equal('franchise', [franchiseId]);
      } else {
        final themeValue = theme?.trim();
        if (themeValue != null && themeValue.isNotEmpty) {
          selectedQuery = Query.equal('theme', themeValue);
        } else {
          final validGenreIds = genreIds.where((id) => id.isNotEmpty).toList();
          if (validGenreIds.isNotEmpty) {
            selectedQuery = Query.equal(r'genres.$id', validGenreIds);
          }
        }
      }

      if (selectedQuery == null) return const [];

      final response = await _tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.moviesTableId,
        ttl: 3600,
        queries: [
          selectedQuery,
          Query.notEqual(r'$id', currentMovieId),
          Query.equal('adult', false),
          Query.select([r'$id', 'title', 'poster_path', 'release_date', 'vote_average']),
          Query.limit(limit),
        ],
      );

      return List<Movies>.unmodifiable(
        response.rows.map((row) {
          final releaseDate = row.data['release_date']?.toString();
          return Movies(
            id: int.tryParse(row.$id),
            title: row.data['title'] as String?,
            posterPath: row.data['poster_path'] as String?,
            releaseDate: releaseDate == null || releaseDate.isEmpty ? null : DateTime.tryParse(releaseDate),
            voteAverage: (row.data['vote_average'] as num?)?.toDouble(),
          );
        }),
      );
    } catch (error, stackTrace) {
      _throwRequestError('fetchSimilarMovies/$currentMovieId', error, stackTrace);
    }
  }

  Future<Map<String, dynamic>> fetchPersonById(String personId) async {
    try {
      final row = await _tables.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.peopleTableId,
        rowId: personId,
        queries: [
          Query.select([
            'adult',
            'also_known_as',
            'biography',
            'birthday',
            'deathday',
            'gender',
            'homepage',
            'imdb_id',
            'known_for_department',
            'name',
            'place_of_birth',
            'popularity',
            'profile_path',
          ]),
        ],
      );

      return Map<String, dynamic>.unmodifiable({...row.data, r'$id': row.$id});
    } catch (error, stackTrace) {
      _throwRequestError('fetchPersonById/$personId', error, stackTrace);
    }
  }

  Future<List<Map<String, dynamic>>> fetchPersonMovieCredits(String personId) async {
    try {
      final credits = <Map<String, dynamic>>[];
      String? cursor;

      do {
        final page = await _tables.listRows(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.movieCastTableId,
          ttl: 3600,
          queries: [
            Query.equal('person.\$id', [personId]),
            Query.select([
              r'$id',
              'character',
              'order',
              'movie.\$id',
              'movie.title',
              'movie.poster_path',
              'movie.release_date',
              'movie.popularity',
            ]),
            Query.limit(pageSize),
            if (cursor != null) Query.cursorAfter(cursor),
          ],
        );

        credits.addAll(page.rows.map((row) => <String, dynamic>{...row.data, r'$id': row.$id}));
        cursor = page.rows.length == pageSize ? page.rows.last.$id : null;
      } while (cursor != null);

      return List<Map<String, dynamic>>.unmodifiable(credits);
    } catch (error, stackTrace) {
      _throwRequestError('fetchPersonMovieCredits/$personId', error, stackTrace);
    }
  }

  Future<List<Map<String, dynamic>>> fetchThemeRows(
    int theme, {
    int? sortOrder,
  }) async {
    try {
      final result = await _tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.themeRowsTableId,
        ttl: 0, // Refreshed right after uploads; a cached list would hide the new rows.
        queries: [
          Query.equal('theme', theme),
          if (sortOrder != null) Query.equal('sort_order', sortOrder),
          Query.orderAsc('sort_order'),
          Query.limit(sortOrder == null ? 100 : 1),
        ],
      );
      return List<Map<String, dynamic>>.unmodifiable(
        result.rows.map((row) => <String, dynamic>{r'$id': row.$id, ...row.data}),
      );
    } catch (error, stackTrace) {
      _throwRequestError('fetchThemeRows/$theme', error, stackTrace);
    }
  }

  /// Next free sort_order for [theme]; 0 when the theme has no rows yet.
  Future<int> nextThemeRowSortOrder(int theme) async {
    try {
      final result = await _tables.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.themeRowsTableId,
        ttl: 0,
        queries: [
          Query.equal('theme', theme),
          Query.orderDesc('sort_order'),
          Query.select(['sort_order']),
          Query.limit(1),
        ],
      );
      if (result.rows.isEmpty) return 0;
      return ((result.rows.first.data['sort_order'] as num?)?.toInt() ?? -1) + 1;
    } catch (error, stackTrace) {
      _throwRequestError('nextThemeRowSortOrder/$theme', error, stackTrace);
    }
  }

  Future<String> createThemeRow({
    required String title,
    required String imageUrl,
    required String imageKey,
    required int theme,
    required int sortOrder,
    bool isActive = true,
  }) async {
    try {
      final row = await _tables.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.themeRowsTableId,
        rowId: ID.unique(),
        data: {
          'title': title,
          'image_url': imageUrl,
          'image_key': imageKey,
          'theme': theme,
          'sort_order': sortOrder,
          'is_active': isActive,
        },
      );
      return row.$id;
    } catch (error, stackTrace) {
      _throwRequestError('createThemeRow', error, stackTrace);
    }
  }

  Future<void> updateThemeRowSortOrder({required String rowId, required int sortOrder}) async {
    try {
      await _tables.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.themeRowsTableId,
        rowId: rowId,
        data: {'sort_order': sortOrder},
      );
    } catch (error, stackTrace) {
      _throwRequestError('updateThemeRowSortOrder/$rowId', error, stackTrace);
    }
  }

  Future<void> updateThemeRowActive({required String rowId, required bool isActive}) async {
    try {
      await _tables.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.themeRowsTableId,
        rowId: rowId,
        data: {'is_active': isActive},
      );
    } catch (error, stackTrace) {
      _throwRequestError('updateThemeRowActive/$rowId', error, stackTrace);
    }
  }

  Never _throwRequestError(String operation, Object error, StackTrace stackTrace) {
    final appwriteError = error is AppwriteException ? error : null;
    Error.throwWithStackTrace(
      AppwriteServiceException(
        operation: operation,
        message: appwriteError?.message ?? appwriteError?.type ?? 'Unexpected request failure',
        code: appwriteError?.code,
        cause: error,
      ),
      stackTrace,
    );
  }
}
