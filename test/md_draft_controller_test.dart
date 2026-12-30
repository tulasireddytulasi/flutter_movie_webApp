import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_details.dart';
import 'package:moviewebapp/app/views/md_editor/md_draft_controller.dart';
import 'package:moviewebapp/app/views/md_editor/md_draft_repository.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';
import 'package:moviewebapp/app/views/md_editor/md_publish_repository.dart';

class _Repository implements MdDraftRepository {
  final List<MdDraft> writes = [];
  final Map<String, MdDraft> stored = {};
  Completer<void>? waitForSave;
  Completer<MdDraft>? waitForRead;
  bool loseFirstResponse = false;
  bool failSave = false;
  bool rejectFirstSave = false;

  @override
  String newId() => 'draft-1';

  @override
  Future<MdDraftPage> list(String ownerId, {String? after}) async =>
      MdDraftPage(
        drafts: [
          for (final draft in stored.values)
            if (draft.ownerId == ownerId)
              MdDraftSummary(id: draft.id, title: draft.details.title),
        ],
        nextCursor: null,
      );

  @override
  Future<MdDraft> read(String id) =>
      waitForRead?.future ?? Future.value(stored[id]!);

  @override
  Future<MdDraft> save(MdDraft draft) async {
    writes.add(draft);
    if (failSave) throw StateError('Save unavailable');
    if (rejectFirstSave) {
      rejectFirstSave = false;
      throw const MdDraftValidationException('Draft is too large');
    }
    final wait = waitForSave;
    if (wait != null) {
      waitForSave = null;
      await wait.future;
    }
    final previous = stored[draft.id];
    if (previous != null &&
        previous.revision == draft.revision + 1 &&
        previous.markdown == draft.markdown) {
      return previous;
    }
    final saved = MdDraft(
      id: draft.id,
      ownerId: draft.ownerId,
      revision: draft.revision + 1,
      markdown: draft.markdown,
      details: draft.details,
    );
    stored[draft.id] = saved;
    if (loseFirstResponse) {
      loseFirstResponse = false;
      throw StateError('Connection lost after save');
    }
    return saved;
  }
}

class _Publisher implements MdPublishRepository {
  final List<(String, int)> calls = [];
  Completer<void>? wait;
  bool fail = false;

  @override
  Future<MdPublication> publish({
    required String draftId,
    required int revision,
  }) async {
    calls.add((draftId, revision));
    if (fail) throw StateError('Publishing unavailable');
    await wait?.future;
    return MdPublication(
      key: 'blog_files/$draftId/v$revision.json',
      revision: revision,
      slug: '$draftId-title',
      alreadyPublished: calls.length > 1,
    );
  }
}

void main() {
  const details = MdBlogDetails(title: 'Title');

  testWidgets('draft changes remain unsaved until Save is pressed', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: MdEditor(draftRepository: repository, userId: 'owner'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Manual save',
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(repository.writes, isEmpty);
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(find.byTooltip('Save draft'));
    await tester.pumpAndSettle();
    expect(repository.writes.single.markdown, 'Manual save');
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('save and publish actions fit a narrow editor', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MdEditor(
                    draftRepository: _Repository(),
                    publisher: _Publisher(),
                    userId: 'owner',
                  ),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Save draft'), findsOneWidget);
    expect(find.byTooltip('Publish'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('signing in does not save edits automatically', () async {
    final repository = _Repository();
    final controller = MdDraftController(
      repository: repository,
      userId: null,
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    controller.update('body', details);
    controller.setUser('owner');
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(repository.writes, isEmpty);
    expect(controller.state.dirty, isTrue);
    expect(await controller.flush(), isTrue);
  });

  test(
    'leaves edits made during an in-flight save for the next save',
    () async {
      final repository = _Repository()..waitForSave = Completer<void>();
      final gate = repository.waitForSave!;
      final controller = MdDraftController(
        repository: repository,
        userId: 'owner',
        onOpen: (_) {},
      );
      addTearDown(controller.close);
      controller.update('first', details);
      final saving = controller.flush();
      controller.update('second', details);
      expect(repository.writes.map((draft) => draft.markdown), ['first']);
      gate.complete();
      expect(await saving, isFalse);
      expect(repository.writes.map((draft) => draft.markdown), ['first']);
      expect(controller.state.dirty, isTrue);
      expect(await controller.flush(), isTrue);
      expect(repository.writes.map((draft) => draft.markdown), [
        'first',
        'second',
      ]);
      expect(repository.writes.last.revision, 1);
      expect(controller.state.dirty, isFalse);
    },
  );

  test('retries the same snapshot after an uncertain save response', () async {
    final repository = _Repository()..loseFirstResponse = true;
    final controller = MdDraftController(
      repository: repository,
      userId: 'owner',
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    controller.update('first', details);
    expect(await controller.flush(), isFalse);
    controller.update('second', details);
    expect(await controller.flush(), isTrue);
    expect(repository.writes.map((draft) => draft.markdown), [
      'first',
      'first',
      'second',
    ]);
    expect(repository.stored['draft-1']!.markdown, 'second');
  });

  test('does not save one account’s edits under another account', () async {
    final repository = _Repository();
    final controller = MdDraftController(
      repository: repository,
      userId: 'first-user',
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    controller.update('private', details);
    controller.setUser('second-user');
    expect(await controller.flush(), isFalse);
    expect(controller.state.dirty, isTrue);
    expect(repository.writes, isEmpty);
    expect(controller.state.error, contains('original account'));
    controller.setUser('first-user');
    expect(await controller.flush(), isTrue);
    expect(repository.writes.single.ownerId, 'first-user');
  });

  test(
    'keeps unverified and interrupted-session edits with their account',
    () async {
      final repository = _Repository();
      final controller = MdDraftController(
        repository: repository,
        userId: 'first-user',
        canSave: false,
        onOpen: (_) {},
      );
      addTearDown(controller.close);
      controller.setUser(null, canSave: false);
      controller.update('private', details);
      controller.setUser('second-user');
      expect(await controller.flush(), isFalse);
      expect(repository.writes, isEmpty);
      controller.setUser('first-user', canSave: false);
      expect(await controller.flush(), isFalse);
      expect(controller.state.error, contains('Verify'));
      controller.setUser('first-user');
      expect(await controller.flush(), isTrue);
      expect(repository.writes.single.ownerId, 'first-user');
    },
  );

  test('allows corrected input after Appwrite rejects a draft', () async {
    final repository = _Repository()..rejectFirstSave = true;
    final controller = MdDraftController(
      repository: repository,
      userId: 'owner',
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    controller.update('too large', details);
    expect(await controller.flush(), isFalse);
    controller.update('corrected', details);
    expect(await controller.flush(), isTrue);
    expect(repository.writes.map((draft) => draft.markdown), [
      'too large',
      'corrected',
    ]);
  });

  test('preserves a 20-page draft when saving and reopening', () async {
    final repository = _Repository();
    MdDraft? opened;
    final controller = MdDraftController(
      repository: repository,
      userId: 'owner',
      onOpen: (draft) => opened = draft,
    );
    addTearDown(controller.close);
    final body = List.generate(
      20,
      (page) => 'Page $page\n${'x' * 5000}',
    ).join('\n\n');
    expect(body.length, greaterThan(100000));
    controller.update(body, details);
    expect(await controller.flush(), isTrue);
    await controller.open('draft-1');
    expect(opened!.markdown, body);
    expect(opened!.details.title, details.title);
  });

  test('does not replace edits made while a draft is loading', () async {
    final repository = _Repository()..waitForRead = Completer<MdDraft>();
    MdDraft? opened;
    final controller = MdDraftController(
      repository: repository,
      userId: 'owner',
      onOpen: (draft) => opened = draft,
    );
    addTearDown(controller.close);
    final opening = controller.open('existing');
    await Future<void>.delayed(Duration.zero);
    controller.update('new local edit', details);
    repository.waitForRead!.complete(
      const MdDraft(
        id: 'existing',
        ownerId: 'owner',
        revision: 1,
        markdown: 'old draft',
        details: details,
      ),
    );
    await opening;
    expect(opened, isNull);
    expect(controller.state.dirty, isTrue);
    expect(controller.state.error, contains('current document changed'));
  });

  test('publishes a saved revision and preserves later edits', () async {
    final repository = _Repository();
    final publisher = _Publisher()..wait = Completer<void>();
    final controller = MdDraftController(
      repository: repository,
      publisher: publisher,
      userId: 'owner',
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    final body = List.generate(20, (page) => 'Page $page ${'x' * 5000}').join();
    controller.update(body, details);
    final publishing = controller.publish();
    while (publisher.calls.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(repository.stored['draft-1']!.markdown, body);
    expect(publisher.calls.single, ('draft-1', 1));
    expect(controller.state.publishing, isTrue);
    expect(controller.beginExit(), isFalse);
    controller.update('new edit', details);
    publisher.wait!.complete();
    await publishing;
    expect(controller.state.dirty, isTrue);
    expect(controller.state.publicationMessage, contains('newer edits'));
    expect(await controller.flush(), isTrue);
    expect(repository.stored['draft-1']!.markdown, 'new edit');
  });

  test(
    'surfaces publishing failures and retries the same saved revision',
    () async {
      final repository = _Repository();
      final publisher = _Publisher()..fail = true;
      final controller = MdDraftController(
        repository: repository,
        publisher: publisher,
        userId: 'owner',
        onOpen: (_) {},
      );
      addTearDown(controller.close);
      controller.update('body', details);
      await controller.publish();
      expect(controller.state.error, contains('Publishing unavailable'));
      publisher.fail = false;
      await controller.publish();
      expect(publisher.calls, [('draft-1', 1), ('draft-1', 1)]);
      expect(
        controller.state.publicationMessage,
        contains('already published'),
      );
    },
  );

  test('does not publish another account’s saved draft', () async {
    final repository = _Repository();
    final publisher = _Publisher();
    final controller = MdDraftController(
      repository: repository,
      publisher: publisher,
      userId: 'first',
      onOpen: (_) {},
    );
    addTearDown(controller.close);
    controller.update('body', details);
    expect(await controller.flush(), isTrue);
    controller.setUser('second');
    await controller.publish();
    expect(publisher.calls, isEmpty);
    expect(controller.state.error, contains('original account'));
  });

  testWidgets('publication requires confirmation', (tester) async {
    final publisher = _Publisher();
    await tester.pumpWidget(
      MaterialApp(
        home: MdEditor(
          draftRepository: _Repository(),
          publisher: publisher,
          userId: 'owner',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Body',
    );
    await tester.tap(find.byTooltip('Publish'));
    await tester.pumpAndSettle();
    expect(find.text('Publish blog?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(publisher.calls, isEmpty);
    await tester.tap(find.byTooltip('Publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish').last);
    await tester.pumpAndSettle();
    expect(publisher.calls, [('draft-1', 1)]);
    expect(find.text('Published revision 1.'), findsOneWidget);
  });

  testWidgets('reopening a draft restores the body and details fields', (
    tester,
  ) async {
    final repository = _Repository()
      ..stored['existing'] = const MdDraft(
        id: 'existing',
        ownerId: 'owner',
        revision: 1,
        markdown: 'Saved body',
        details: MdBlogDetails(title: 'Saved title'),
      );
    await tester.pumpWidget(
      MaterialApp(
        home: MdEditor(draftRepository: repository, userId: 'owner'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blog Details'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('blog-details-title')),
      'New title',
    );
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'New body',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved title').first);
    await tester.pumpAndSettle();

    final body = tester.widget<TextField>(
      find.byKey(const ValueKey('markdown-text-input')),
    );
    final title = tester.widget<TextFormField>(
      find.byKey(const ValueKey('blog-details-title')),
    );
    expect(body.controller!.text, 'Saved body');
    expect(title.initialValue, 'Saved title');
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed save keeps edits when navigation is cancelled', (
    tester,
  ) async {
    final repository = _Repository()..failSave = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MdEditor(draftRepository: repository, userId: 'owner'),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Keep these edits',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsWidgets);
    expect(repository.writes, isEmpty);
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    expect(repository.writes.length, 1);
    expect(find.textContaining('Save unavailable'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('markdown-text-input')))
          .controller!
          .text,
      'Keep these edits',
    );
  });

  testWidgets('switching drafts requires an explicit save or discard', (
    tester,
  ) async {
    final repository = _Repository()
      ..stored['existing'] = const MdDraft(
        id: 'existing',
        ownerId: 'owner',
        revision: 1,
        markdown: 'Saved body',
        details: MdBlogDetails(title: 'Saved title'),
      );
    await tester.pumpWidget(
      MaterialApp(
        home: MdEditor(draftRepository: repository, userId: 'owner'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Unsaved body',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved title').first);
    await tester.pumpAndSettle();
    expect(find.text('Save your changes before continuing?'), findsOneWidget);
    expect(repository.writes, isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('markdown-text-input')))
          .controller!
          .text,
      'Unsaved body',
    );
    await tester.tap(find.text('Saved title').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(repository.writes, isEmpty);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('markdown-text-input')))
          .controller!
          .text,
      'Saved body',
    );
  });

  testWidgets('save choice persists edits before switching drafts', (
    tester,
  ) async {
    final repository = _Repository()
      ..stored['existing'] = const MdDraft(
        id: 'existing',
        ownerId: 'owner',
        revision: 1,
        markdown: 'Saved body',
        details: MdBlogDetails(title: 'Saved title'),
      );
    await tester.pumpWidget(
      MaterialApp(
        home: MdEditor(draftRepository: repository, userId: 'owner'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Current changes',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved title').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    expect(repository.writes.single.markdown, 'Current changes');
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('markdown-text-input')))
          .controller!
          .text,
      'Saved body',
    );
  });

  testWidgets('discarding when leaving does not save', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MdEditor(draftRepository: repository, userId: 'owner'),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('markdown-text-input')),
      'Discard me',
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(repository.writes, isEmpty);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsOneWidget);
    expect(repository.writes, isEmpty);
  });
}
