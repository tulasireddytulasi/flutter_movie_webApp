import 'dart:developer' as developer;

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:moviewebapp/app/core/config/appwrite_config.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_details.dart';
import 'package:moviewebapp/app/views/md_editor/md_draft_repository.dart';

class AppwriteBlogDrafts implements MdDraftRepository {
  AppwriteBlogDrafts(this._tables);

  final TablesDB _tables;
  static const _database = AppwriteConfig.databaseId;
  static const _table = AppwriteConfig.blogDraftsTableId;
  static const _pageSize = 25;

  @override
  String newId() => ID.unique();

  @override
  Future<MdDraftPage> list(String ownerId, {String? after}) async {
    final result = await _tables.listRows(
      databaseId: _database,
      tableId: _table,
      ttl: 0,
      total: false,
      queries: [
        Query.select(['\$id', 'author_id', 'title']),
        Query.limit(_pageSize),
        if (after != null) Query.cursorAfter(after),
      ],
    );
    return MdDraftPage(
      drafts: [
        for (final row in result.rows)
          if (row.data['author_id'] == ownerId)
            MdDraftSummary(
              id: row.$id,
              title: (row.data['title'] as String?) ?? '',
            ),
      ],
      nextCursor: result.rows.length == _pageSize ? result.rows.last.$id : null,
    );
  }

  @override
  Future<MdDraft> read(String id) async => _fromRow(
    await _tables.getRow(databaseId: _database, tableId: _table, rowId: id),
  );

  MdDraft _fromRow(models.Row row) => MdDraft(
    id: row.$id,
    ownerId: row.data['author_id'] as String,
    revision: (row.data['revision'] as int?) ?? 1,
    markdown: (row.data['markdown'] as String?) ?? '',
    details: MdBlogDetails(
      category: (row.data['category'] as String?) ?? '',
      title: (row.data['title'] as String?) ?? '',
      coverUrl: (row.data['cover_url'] as String?) ?? '',
      summary: (row.data['summary'] as String?) ?? '',
    ),
  );

  Map<String, Object> _data(MdDraft draft, int revision) => {
    'author_id': draft.ownerId,
    'category': draft.details.category,
    'title': draft.details.title,
    'cover_url': draft.details.coverUrl,
    'summary': draft.details.summary,
    'markdown': draft.markdown,
    'revision': revision,
  };

  bool _matches(MdDraft actual, MdDraft attempted) =>
      actual.ownerId == attempted.ownerId &&
      actual.revision == attempted.revision + 1 &&
      actual.markdown == attempted.markdown &&
      actual.details.category == attempted.details.category &&
      actual.details.title == attempted.details.title &&
      actual.details.coverUrl == attempted.details.coverUrl &&
      actual.details.summary == attempted.details.summary;

  @override
  Future<MdDraft> save(MdDraft draft) async {
    try {
      return await _save(draft);
    } on AppwriteException catch (error) {
      if (error.code == 400 || error.code == 413) {
        throw MdDraftValidationException(
          error.message ?? 'The draft was rejected by Appwrite.',
        );
      }
      rethrow;
    }
  }

  Future<MdDraft> _save(MdDraft draft) async {
    if (draft.revision == 0) {
      try {
        return _fromRow(
          await _tables.createRow(
            databaseId: _database,
            tableId: _table,
            rowId: draft.id,
            data: _data(draft, 1),
            permissions: [
              Permission.read(Role.user(draft.ownerId)),
              Permission.update(Role.user(draft.ownerId)),
              Permission.delete(Role.user(draft.ownerId)),
            ],
          ),
        );
      } on AppwriteException catch (error) {
        if (error.code != 409) rethrow;
        final current = await read(draft.id);
        if (_matches(current, draft)) return current;
        throw StateError('The draft ID is already in use.');
      }
    }

    final current = await read(draft.id);
    if (_matches(current, draft)) return current;
    if (current.ownerId != draft.ownerId ||
        current.revision != draft.revision) {
      throw StateError(
        'This draft changed elsewhere. Copy your edits before reopening it.',
      );
    }

    final transaction = await _tables.createTransaction();
    try {
      await _tables.updateRow(
        databaseId: _database,
        tableId: _table,
        rowId: draft.id,
        data: _data(draft, draft.revision + 1),
        transactionId: transaction.$id,
      );
      final stagedAgainst = await read(draft.id);
      if (stagedAgainst.ownerId != draft.ownerId ||
          stagedAgainst.revision != draft.revision) {
        throw StateError(
          'This draft changed elsewhere. Copy your edits before reopening it.',
        );
      }
      await _tables.updateTransaction(
        transactionId: transaction.$id,
        commit: true,
      );
    } catch (error, stack) {
      try {
        await _tables.updateTransaction(
          transactionId: transaction.$id,
          rollback: true,
        );
      } catch (rollbackError, rollbackStack) {
        developer.log(
          'Could not roll back draft transaction',
          error: rollbackError,
          stackTrace: rollbackStack,
        );
      }
      Error.throwWithStackTrace(error, stack);
    }
    return MdDraft(
      id: draft.id,
      ownerId: draft.ownerId,
      revision: draft.revision + 1,
      markdown: draft.markdown,
      details: draft.details,
    );
  }
}
