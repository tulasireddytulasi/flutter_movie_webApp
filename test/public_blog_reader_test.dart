import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moviewebapp/app/theme/app_theme.dart';
import 'package:moviewebapp/app/views/blogs_screen/blogs_screen2.dart';
import 'package:moviewebapp/app/views/blogs_screen/public_blog_reader.dart';
import 'package:moviewebapp/app/views/blogs_screen/public_blog_repository.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_preview.dart';

Map<String, dynamic> _metadata() => {
  'id': 'draft-1',
  'slug': 'draft-1-first-post',
  'title': 'First post',
  'category': 'Film',
  'coverUrl': '',
  'summary': 'A summary',
  'authorName': 'An author',
  'readingTimeMinutes': 2,
  'publishedAt': '2026-12-30T00:00:00.000Z',
  'contentFileKey': 'blog_files/draft-1/v2.json',
  'revision': 2,
};

class _Repository implements PublicBlogRepository {
  bool failList = false;
  String coverUrl = '';
  final List<String?> cursors = [];

  @override
  Future<PublicBlogPage> list({String? cursor}) async {
    cursors.add(cursor);
    if (failList) throw const PublicBlogException('Network error');
    final post = PublicBlog.fromJson(_metadata());
    return PublicBlogPage(
      posts: [post],
      nextCursor: cursor == null ? 'draft-1' : null,
    );
  }

  @override
  Future<PublicBlogArticle> read(String slug) async {
    if (slug != 'draft-1-first-post') throw const PublicBlogNotFound();
    return PublicBlogArticle(
      post: PublicBlog.fromJson(_metadata()..['coverUrl'] = coverUrl),
      markdown: '# Reader heading\n\nReader paragraph',
    );
  }
}

void main() {
  test('loads the full slug and the matching versioned R2 document', () async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      if (request.url.path == '/public-blogs') {
        return http.Response(jsonEncode({'post': _metadata()}), 200);
      }
      return http.Response(
        jsonEncode({
          'schemaVersion': 1,
          'postId': 'draft-1',
          'revision': 2,
          'markdown': 'Content',
        }),
        200,
      );
    });
    final repository = HttpPublicBlogRepository(client: client);
    final result = await repository.read('draft-1-first-post');
    expect(requests.first.queryParameters['slug'], 'draft-1-first-post');
    expect(requests.last.path, '/blog_files/draft-1/v2.json');
    expect(result.markdown, 'Content');
    client.close();
  });

  test('rejects invalid publication references and missing posts', () async {
    final badKey = _metadata()..['contentFileKey'] = 'another-file.json';
    expect(
      () => PublicBlog.fromJson(badKey),
      throwsA(isA<PublicBlogException>()),
    );
    final client = MockClient((_) async => http.Response('{}', 404));
    final repository = HttpPublicBlogRepository(client: client);
    await expectLater(
      repository.read('missing'),
      throwsA(isA<PublicBlogNotFound>()),
    );
    client.close();
  });

  test('rejects a document with a different revision', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/public-blogs') {
        return http.Response(jsonEncode({'post': _metadata()}), 200);
      }
      return http.Response(
        jsonEncode({
          'schemaVersion': 1,
          'postId': 'draft-1',
          'revision': 1,
          'markdown': 'Stale content',
        }),
        200,
      );
    });
    final repository = HttpPublicBlogRepository(client: client);
    await expectLater(
      repository.read('draft-1-first-post'),
      throwsA(isA<PublicBlogException>()),
    );
    client.close();
  });

  test('reads a large published article without truncation', () async {
    final markdown = List.generate(
      20,
      (page) => 'Page $page ${'x' * 5000}',
    ).join('\n');
    final client = MockClient((request) async {
      if (request.url.path == '/public-blogs') {
        return http.Response(jsonEncode({'post': _metadata()}), 200);
      }
      return http.Response(
        jsonEncode({
          'schemaVersion': 1,
          'postId': 'draft-1',
          'revision': 2,
          'markdown': markdown,
        }),
        200,
      );
    });
    final repository = HttpPublicBlogRepository(client: client);
    expect((await repository.read('draft-1-first-post')).markdown, markdown);
    client.close();
  });

  test('rejects responses larger than the publication limit', () async {
    final client = MockClient(
      (_) async => http.Response('x' * (8 * 1024 * 1024 + 1), 200),
    );
    final repository = HttpPublicBlogRepository(client: client);
    await expectLater(
      repository.list(),
      throwsA(
        isA<PublicBlogException>().having(
          (error) => error.message,
          'message',
          contains('8 MiB'),
        ),
      ),
    );
    client.close();
  });

  testWidgets('lists posts, loads more, and opens the Markdown reader', (
    tester,
  ) async {
    final repository = _Repository();
    final router = GoRouter(
      initialLocation: '/blogs',
      routes: [
        GoRoute(
          path: '/blogs',
          builder: (_, _) => BlogsScreen2(repository: repository),
        ),
        GoRoute(
          path: '/blog/:slug',
          builder: (_, state) => PublicBlogReader(
            slug: state.pathParameters['slug']!,
            repository: repository,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('First post'), findsOneWidget);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(repository.cursors, [null, 'draft-1']);
    await tester.tap(find.text('First post').first);
    await tester.pumpAndSettle();
    expect(find.text('Reader heading'), findsOneWidget);
    expect(find.text('Reader paragraph'), findsOneWidget);
    expect(find.textContaining('An author'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows errors and retries the blog list', (tester) async {
    final repository = _Repository()..failList = true;
    await tester.pumpWidget(
      MaterialApp(home: BlogsScreen2(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Network error'), findsOneWidget);
    repository.failList = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('First post'), findsOneWidget);
  });

  testWidgets('new blog screen retains the editor action', (tester) async {
    final router = GoRouter(
      initialLocation: '/blogs',
      routes: [
        GoRoute(
          path: '/blogs',
          builder: (_, _) => BlogsScreen2(repository: _Repository()),
        ),
        GoRoute(
          path: '/markdown-editor',
          builder: (_, _) => const Scaffold(body: Text('Editor screen')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open Markdown editor'));
    await tester.pumpAndSettle();
    expect(find.text('Editor screen'), findsOneWidget);
  });

  testWidgets('reader displays a missing post', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PublicBlogReader(slug: 'missing', repository: _Repository()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Blog not found.'), findsOneWidget);
  });

  testWidgets('reader matches preview layout and toggles its theme', (
    tester,
  ) async {
    final repository = _Repository()
      ..coverUrl = 'https://example.com/cover.jpg';
    final theme = AppTheme.getDarkTheme();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: PublicBlogReader(
          slug: 'draft-1-first-post',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final category = find.text('FILM');
    final title = find.text('First post');
    final cover = find.byType(MarkdownNetworkImage);
    final summary = find.text('A summary');
    final byline = find.textContaining('An author');
    expect(category, findsOneWidget);
    expect(cover, findsOneWidget);
    expect(
      tester.getTopLeft(category).dy,
      lessThan(tester.getTopLeft(title).dy),
    );
    expect(tester.getTopLeft(title).dy, lessThan(tester.getTopLeft(cover).dy));
    expect(
      tester.getTopLeft(cover).dy,
      lessThan(tester.getTopLeft(summary).dy),
    );
    expect(
      tester.getTopLeft(summary).dy,
      lessThan(tester.getTopLeft(byline).dy),
    );
    expect(find.textContaining('2 min read'), findsOneWidget);
    expect(find.textContaining('The Friday Movies Editorial'), findsNothing);
    var section = tester.widget<Container>(
      find.byKey(const ValueKey('blog-preview-section-0')),
    );
    expect(
      (section.decoration! as BoxDecoration).color,
      theme.colorScheme.surface,
    );
    final background = tester.widget<ColoredBox>(
      find
          .ancestor(
            of: find.byType(MarkdownPreview),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(background.color, theme.scaffoldBackgroundColor);
    expect(find.byTooltip('Use light preview'), findsOneWidget);
    await tester.tap(find.byTooltip('Use light preview'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Use dark preview'), findsOneWidget);
    section = tester.widget<Container>(
      find.byKey(const ValueKey('blog-preview-section-0')),
    );
    expect(
      (section.decoration! as BoxDecoration).color,
      AppTheme.getLightTheme().colorScheme.surface,
    );
    expect(find.text('First post'), findsOneWidget);
    expect(find.textContaining('An author'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
