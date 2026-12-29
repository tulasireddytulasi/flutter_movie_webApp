import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_preview.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_details.dart';
import 'package:moviewebapp/app/views/md_editor/md_blog_preview.dart';

void main() {
  testWidgets('article header and body share the centered card width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MdBlogPreview(
            details: const MdBlogDetails(title: 'Title'),
            document: MarkdownDocument(
              blocks: [
                MarkdownParagraph(children: [const MarkdownText('Short body')]),
              ],
            ),
            themeInverted: false,
            onToggleTheme: () {},
          ),
        ),
      ),
    );
    final header = find.byKey(const ValueKey('blog-preview-section-0'));
    final body = find.byKey(const ValueKey('blog-preview-section-1'));
    expect(tester.getSize(header).width, 780);
    expect(tester.getSize(body).width, 780);
    expect(tester.getTopLeft(header).dx, tester.getTopLeft(body).dx);
    expect(tester.getTopLeft(header).dy, lessThan(tester.getTopLeft(body).dy));
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cover uses a 16:9 crop and the shared Unsplash URL handling', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MdBlogPreview(
            details: const MdBlogDetails(
              title: 'Cover title',
              coverUrl:
                  'https://images.unsplash.com/photo-123?auto=format&w=1200',
            ),
            document: MarkdownDocument(blocks: const []),
            themeInverted: false,
            onToggleTheme: () {},
          ),
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    final request = Uri.parse((image.image as NetworkImage).url);
    expect(request.queryParameters['fm'], 'jpg');
    expect(request.queryParameters['auto'], isNull);
    expect(request.queryParameters['w'], '1200');
    expect(image.fit, BoxFit.cover);
    expect(image.semanticLabel, 'Cover title');
    expect(
      tester.widget<AspectRatio>(find.byType(AspectRatio)).aspectRatio,
      16 / 9,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders block and inline AST nodes with the active theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final document = MarkdownDocument(
      blocks: [
        MarkdownHeading(
          level: 1,
          children: [const MarkdownText('Preview heading')],
        ),
        MarkdownParagraph(
          children: [
            const MarkdownText('A '),
            MarkdownBold(children: [const MarkdownText('bold')]),
            const MarkdownText(' and '),
            const MarkdownInlineCode('code'),
            const MarkdownText(' '),
            MarkdownLink(
              children: [const MarkdownText('link')],
              destination: 'https://example.com',
              title: 'Link title',
            ),
            const MarkdownText(' '),
            const MarkdownInlineImage(alt: 'Inline art', source: 'art.png'),
          ],
        ),
        MarkdownBlockquote(
          blocks: [
            MarkdownParagraph(children: [const MarkdownText('Quoted text')]),
          ],
        ),
        MarkdownListBlock(
          isOrdered: true,
          startNumber: 2,
          items: [
            MarkdownListItem(
              blocks: [
                MarkdownParagraph(
                  children: [const MarkdownText('Numbered item')],
                ),
              ],
            ),
          ],
        ),
        const MarkdownFencedCodeBlock(language: 'dart', code: 'print("code");'),
        const MarkdownSequenceDiagramBlock(source: 'A->B: hello'),
        const MarkdownFlowchartDiagramBlock(source: 'A-->B'),
        const MarkdownImageBlock(alt: 'Block art', source: 'block.png'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MarkdownPreview(document: document)),
      ),
    );

    expect(find.text('Preview heading'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().startsWith('A bold and code link'),
      ),
      findsOneWidget,
    );
    expect(find.text('Quoted text'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    expect(find.text('Numbered item'), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
    expect(find.text('print("code");'), findsOneWidget);
    expect(find.text('A->B: hello'), findsOneWidget);
    expect(find.text('A-->B'), findsOneWidget);
    expect(find.text('Inline art'), findsOneWidget);
    expect(find.text('Block art'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes an optional link activation callback', (tester) async {
    var activatedDestination = '';
    final document = MarkdownDocument(
      blocks: [
        MarkdownParagraph(
          children: [
            MarkdownLink(
              children: [const MarkdownText('Open site')],
              destination: 'https://example.com/page',
              title: 'Example',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownPreview(
            document: document,
            onLinkTap: (destination) => activatedDestination = destination,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open site'));
    expect(activatedDestination, 'https://example.com/page');
    final link = find.ancestor(
      of: find.text('Open site'),
      matching: find.byType(InkWell),
    );
    expect(tester.widget<InkWell>(link).mouseCursor, SystemMouseCursors.click);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Open site')));
    await tester.pump();
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );
    await mouse.removePointer();
  });

  testWidgets('long clickable links fit a narrow preview', (tester) async {
    final document = MarkdownDocument(
      blocks: [
        MarkdownParagraph(
          children: [
            MarkdownLink(
              children: [
                const MarkdownText(
                  'A very long link label that needs to wrap in a narrow pane',
                ),
              ],
              destination: 'https://example.com',
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 140,
              child: MarkdownPreview(document: document, onLinkTap: (_) {}),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'blog preview rejects unsafe links and reports unavailable tabs',
    (tester) async {
      final document = MarkdownDocument(
        blocks: [
          MarkdownParagraph(
            children: [
              MarkdownLink(
                children: [const MarkdownText('Unsafe')],
                destination: 'javascript:alert',
              ),
              const MarkdownText(' '),
              MarkdownLink(
                children: [const MarkdownText('Valid')],
                destination: 'https://google.com',
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MdBlogPreview(
              details: const MdBlogDetails(),
              document: document,
              themeInverted: false,
              onToggleTheme: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.text('Unsafe'));
      await tester.pumpAndSettle();
      expect(
        find.text('Only valid HTTP and HTTPS links can be opened.'),
        findsOneWidget,
      );
      if (!kIsWeb) {
        ScaffoldMessenger.of(
          tester.element(find.byType(MdBlogPreview)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Valid'));
        await tester.pumpAndSettle();
        expect(
          find.text('Opening links is only supported in a browser.'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('requests Unsplash auto-format images as JPEG', (tester) async {
    const source =
        'https://images.unsplash.com/photo-1509635214689-98ef31ec7e82'
        '?auto=format&fit=crop&w=1200&q=80';
    final document = MarkdownDocument(
      blocks: [const MarkdownImageBlock(alt: '', source: source)],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MarkdownPreview(document: document)),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image as NetworkImage;
    final requestUri = Uri.parse(provider.url);
    expect(requestUri.host, 'images.unsplash.com');
    expect(requestUri.queryParameters['auto'], isNull);
    expect(requestUri.queryParameters['fm'], 'jpg');
    expect(requestUri.queryParameters['fit'], 'crop');
    expect(requestUri.queryParameters['w'], '1200');
    expect(requestUri.queryParameters['q'], '80');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows an empty state and safely falls back for local image paths',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MarkdownPreview(document: MarkdownDocument(blocks: const [])),
          ),
        ),
      );
      expect(
        find.text('Your Markdown preview will appear here as you write.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MarkdownPreview(
              document: MarkdownDocument(
                blocks: [
                  const MarkdownImageBlock(
                    alt: 'Local image',
                    source: 'photo.png',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Local image'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
