import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';

void main() {
  test('document and nested child collections are immutable snapshots', () {
    final paragraphChildren = <MarkdownInline>[const MarkdownText('hello')];
    final quoteBlocks = <MarkdownBlock>[
      MarkdownParagraph(children: paragraphChildren),
    ];
    final documentBlocks = <MarkdownBlock>[
      MarkdownBlockquote(blocks: quoteBlocks),
    ];
    final document = MarkdownDocument(blocks: documentBlocks);

    paragraphChildren.add(const MarkdownText(' changed'));
    quoteBlocks.clear();
    documentBlocks.clear();

    expect(document.blocks, hasLength(1));
    final quote = document.blocks.single as MarkdownBlockquote;
    expect(quote.blocks, hasLength(1));
    final paragraph = quote.blocks.single as MarkdownParagraph;
    expect(paragraph.children, hasLength(1));
    expect((paragraph.children.single as MarkdownText).value, 'hello');
    expect(
      () => document.blocks.add(const MarkdownFencedCodeBlock(code: '')),
      throwsUnsupportedError,
    );
    expect(() => paragraph.children.clear(), throwsUnsupportedError);
  });

  test('models the planned block, inline, list, and diagram structures', () {
    final styledText = MarkdownStyledText(
      children: [
        MarkdownLink(
          children: [const MarkdownText('read more')],
          destination: '/guide',
          title: 'Guide',
        ),
      ],
      style: MarkdownInlineStyle(
        color: '#E91E63',
        size: 24,
        weight: MarkdownFontWeight.bold,
        fontFamily: 'monospace',
        backgroundColor: '#FFF3CD',
      ),
    );
    final document = MarkdownDocument(
      blocks: [
        MarkdownHeading(level: 1, children: [const MarkdownText('Title')]),
        MarkdownParagraph(
          children: [
            MarkdownBold(children: [const MarkdownText('bold')]),
            MarkdownItalic(children: [const MarkdownText('italic')]),
            const MarkdownInlineCode('code'),
            const MarkdownInlineImage(alt: 'cover', source: 'cover.png'),
            styledText,
          ],
        ),
        MarkdownListBlock(
          isOrdered: true,
          startNumber: 3,
          items: [
            MarkdownListItem(
              blocks: [
                MarkdownParagraph(children: [const MarkdownText('item')]),
              ],
            ),
          ],
        ),
        MarkdownBlockquote(
          blocks: [MarkdownFencedCodeBlock(language: 'dart', code: 'main();')],
        ),
        const MarkdownImageBlock(alt: 'diagram', source: 'diagram.png'),
        const MarkdownSequenceDiagramBlock(source: 'Alice->Bob: Hi'),
        const MarkdownFlowchartDiagramBlock(source: 'A-->B'),
      ],
    );

    expect(document.blocks[0], isA<MarkdownHeading>());
    expect(document.blocks[1], isA<MarkdownParagraph>());
    expect(document.blocks[2], isA<MarkdownListBlock>());
    expect(document.blocks[3], isA<MarkdownBlockquote>());
    expect(document.blocks[4], isA<MarkdownImageBlock>());
    expect(document.blocks[5], isA<MarkdownSequenceDiagramBlock>());
    expect(document.blocks[6], isA<MarkdownFlowchartDiagramBlock>());
    final paragraph = document.blocks[1] as MarkdownParagraph;
    expect(paragraph.children.map((node) => node.runtimeType), [
      MarkdownBold,
      MarkdownItalic,
      MarkdownInlineCode,
      MarkdownInlineImage,
      MarkdownStyledText,
    ]);
  });

  test('enforces valid heading levels, list numbers, and inline sizes', () {
    expect(
      () => MarkdownHeading(level: 0, children: const []),
      throwsRangeError,
    );
    expect(
      () => MarkdownHeading(level: 7, children: const []),
      throwsRangeError,
    );
    expect(
      () => MarkdownListBlock(isOrdered: true, startNumber: 0, items: const []),
      throwsRangeError,
    );
    expect(() => MarkdownInlineStyle(size: 0), throwsRangeError);
    expect(() => MarkdownInlineStyle(size: double.infinity), throwsRangeError);
  });
}
