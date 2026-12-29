import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_preview.dart';

void main() {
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
