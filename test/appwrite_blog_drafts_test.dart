import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/core/responses/appwrite_blog_drafts.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_details.dart';
import 'package:moviewebapp/app/views/md_editor/md_draft_repository.dart';

class _Tables extends Fake implements TablesDB {
  Map<String, dynamic>? row;
  Map<String, dynamic>? staged;
  List<String>? permissions;
  bool loseCreateResponse = false;
  bool changeBeforeStageReturns = false;
  bool committed = false;
  bool rolledBack = false;
  List<models.Row> listedRows = [];
  List<String>? listQueries;

  models.Row _row() => models.Row.fromMap({'\$id': 'draft', ...?row});
  models.Transaction _transaction() =>
      models.Transaction.fromMap({'\$id': 'tx'});

  @override
  Future<models.RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    listQueries = queries;
    return models.RowList(total: 0, rows: listedRows);
  }

  @override
  Future<models.Row> createRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    if (row != null) throw AppwriteException('Already exists', 409);
    row = Map<String, dynamic>.from(data);
    this.permissions = permissions;
    if (loseCreateResponse) {
      loseCreateResponse = false;
      throw AppwriteException('Connection lost');
    }
    return _row();
  }

  @override
  Future<models.Row> getRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    List<String>? queries,
    String? transactionId,
  }) async => _row();

  @override
  Future<models.Transaction> createTransaction({int? ttl}) async =>
      _transaction();

  @override
  Future<models.Row> updateRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    staged = Map<String, dynamic>.from(data!);
    if (changeBeforeStageReturns) {
      row = {...row!, 'revision': 2, 'markdown': 'other writer'};
    }
    return _row();
  }

  @override
  Future<models.Transaction> updateTransaction({
    required String transactionId,
    bool? commit,
    bool? rollback,
  }) async {
    if (commit == true) {
      committed = true;
      row = staged;
    }
    if (rollback == true) rolledBack = true;
    return _transaction();
  }
}

void main() {
  const draft = MdDraft(
    id: 'draft',
    ownerId: 'owner',
    revision: 0,
    markdown: 'body',
    details: MdBlogDetails(title: 'title'),
  );

  test('creates an owner-only row and recovers a lost response', () async {
    final tables = _Tables()..loseCreateResponse = true;
    final repository = AppwriteBlogDrafts(tables);
    await expectLater(
      repository.save(draft),
      throwsA(isA<AppwriteException>()),
    );
    final saved = await repository.save(draft);
    expect(saved.revision, 1);
    expect(tables.permissions, [
      'read("user:owner")',
      'update("user:owner")',
      'delete("user:owner")',
    ]);
  });

  test('commits updates against the expected revision', () async {
    final tables = _Tables();
    final repository = AppwriteBlogDrafts(tables);
    final created = await repository.save(draft);
    final updated = await repository.save(created);
    expect(updated.revision, 2);
    expect(tables.committed, isTrue);
    expect(tables.row!['revision'], 2);
  });

  test('rejects a change between initial read and staging', () async {
    final tables = _Tables();
    final repository = AppwriteBlogDrafts(tables);
    final created = await repository.save(draft);
    tables.changeBeforeStageReturns = true;
    await expectLater(repository.save(created), throwsA(isA<StateError>()));
    expect(tables.committed, isFalse);
    expect(tables.rolledBack, isTrue);
    expect(tables.row!['markdown'], 'other writer');
  });

  test(
    'lists metadata only and supplies a cursor for additional drafts',
    () async {
      final tables = _Tables()
        ..listedRows = [
          for (var i = 0; i < 25; i++)
            models.Row.fromMap({
              '\$id': 'draft-$i',
              'author_id': i == 0 ? 'another-user' : 'owner',
              'title': 'Draft $i',
            }),
        ];
      final page = await AppwriteBlogDrafts(
        tables,
      ).list('owner', after: 'previous');
      expect(page.drafts.length, 24);
      expect(page.nextCursor, 'draft-24');
      final queries = tables.listQueries!.map(jsonDecode).toList();
      final selection = queries.firstWhere(
        (query) => query['method'] == 'select',
      );
      expect(selection['values'], containsAll(['\$id', 'author_id', 'title']));
      expect(selection['values'], isNot(contains('markdown')));
      final cursor = queries.firstWhere(
        (query) => query['method'] == 'cursorAfter',
      );
      expect(cursor['values'], ['previous']);
    },
  );
}
