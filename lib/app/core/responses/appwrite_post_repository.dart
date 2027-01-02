import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:moviewebapp/app/core/config/appwrite_config.dart';
import 'package:moviewebapp/app/models/post_model.dart';

class PostPage {
  const PostPage({required this.posts, required this.nextCursor});

  final List<PostModel> posts;
  final String? nextCursor;
}

abstract interface class PostRepository {
  /// Pinned posts (pin_order asc, newest first), then unpinned posts
  /// newest-first, cursor-paginated. The pinned section is returned
  /// separately so the feed can pin it above the stream.
  Future<PostPage> listFeed({String? cursor});

  /// Video posts only (media_kind = video), newest-first, for the
  /// dedicated video viewer.
  Future<PostPage> listVideos({String? cursor});

  /// Pinned section, fetched once with the first feed page.
  Future<List<PostModel>> listPinned();
}

class AppwritePostRepository implements PostRepository {
  // Use the supplied database service, or connect to the configured project.
  AppwritePostRepository({TablesDB? tables})
    : _tables =
          tables ??
          TablesDB(
            Client()
              ..setEndpoint(AppwriteConfig.endpoint)
              ..setProject(AppwriteConfig.projectId),
          );

  final TablesDB _tables;
  static const _pageSize = 20;

  @override
  Future<List<PostModel>> listPinned() async {
    final result = await _tables.listRows(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.postsTableId,
      total: false,
      queries: [
        Query.equal('is_pinned', true),
        Query.orderAsc('pin_order'),
        Query.orderDesc('\$createdAt'),
        Query.limit(50),
      ],
    );
    return [for (final row in result.rows) _fromRow(row)];
  }

  @override
  Future<PostPage> listFeed({String? cursor}) async {
    final result = await _tables.listRows(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.postsTableId,
      total: false,
      queries: [
        Query.equal('is_pinned', false),
        Query.orderDesc('\$createdAt'),
        Query.limit(_pageSize),
        if (cursor != null) Query.cursorAfter(cursor),
      ],
    );
    return _page(result);
  }

  @override
  Future<PostPage> listVideos({String? cursor}) async {
    final result = await _tables.listRows(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.postsTableId,
      total: false,
      queries: [
        Query.equal('media_kind', 'video'),
        Query.orderDesc('\$createdAt'),
        Query.limit(_pageSize),
        if (cursor != null) Query.cursorAfter(cursor),
      ],
    );
    return _page(result);
  }

  PostPage _page(models.RowList result) => PostPage(
    posts: [for (final row in result.rows) _fromRow(row)],
    nextCursor: result.rows.length == _pageSize ? result.rows.last.$id : null,
  );

  PostModel _fromRow(models.Row row) => PostModel.fromAppwrite(row.data, id: row.$id, createdAt: row.$createdAt);
}
