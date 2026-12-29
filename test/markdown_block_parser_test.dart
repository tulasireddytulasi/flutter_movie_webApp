import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_block_parser.dart';

void main() {
  const parser = MarkdownBlockParser();

  test('parses ATX headings and joins paragraph soft wraps', () {
    final document = parser.parse(
      '#**Title** ###\n## Second\n###### Small\n\nFirst line\nsecond *line*',
    );

    expect(document.blocks, hasLength(4));
    final first = document.blocks[0] as MarkdownHeading;
    expect(first.level, 1);
    expect(first.children.single, isA<MarkdownBold>());
    expect(
      ((first.children.single as MarkdownBold).children.single as MarkdownText)
          .value,
      'Title',
    );
    final second = document.blocks[1] as MarkdownHeading;
    expect(second.level, 2);
    expect((second.children.single as MarkdownText).value, 'Second');
    final sixth = document.blocks[2] as MarkdownHeading;
    expect(sixth.level, 6);
    final paragraph = document.blocks[3] as MarkdownParagraph;
    expect(
      (paragraph.children.first as MarkdownText).value,
      'First line\nsecond ',
    );
    expect(
      ((paragraph.children[1] as MarkdownItalic).children.single
              as MarkdownText)
          .value,
      'line',
    );
  });

  test('parses nested blockquotes and unordered and ordered lists', () {
    final document = parser.parse(
      '> **quoted** paragraph\n> - *quoted item*\n\n'
      '- first\n- second\n  **continuation**\n  - nested\n\n'
      '3. third\n4) fourth',
    );

    expect(document.blocks, hasLength(3));
    final quote = document.blocks[0] as MarkdownBlockquote;
    expect(quote.blocks, hasLength(2));
    final quotedParagraph = quote.blocks[0] as MarkdownParagraph;
    expect(quotedParagraph.children.first, isA<MarkdownBold>());
    final quotedList = quote.blocks[1] as MarkdownListBlock;
    final quotedItem =
        quotedList.items.single.blocks.single as MarkdownParagraph;
    expect(quotedItem.children.single, isA<MarkdownItalic>());

    final unordered = document.blocks[1] as MarkdownListBlock;
    expect(unordered.isOrdered, isFalse);
    expect(unordered.items, hasLength(2));
    expect(unordered.items[0].blocks, hasLength(1));
    expect(unordered.items[1].blocks, hasLength(2));
    final continuation = unordered.items[1].blocks.first as MarkdownParagraph;
    expect(continuation.children.last, isA<MarkdownBold>());
    expect(unordered.items[1].blocks[1], isA<MarkdownListBlock>());

    final ordered = document.blocks[2] as MarkdownListBlock;
    expect(ordered.isOrdered, isTrue);
    expect(ordered.startNumber, 3);
    expect(ordered.items, hasLength(2));
  });

  test('recognizes images with angle destinations and optional titles', () {
    final document = parser.parse(
      '![cover](<assets/cover image.png> "Cover title")\n'
      '![icon](icons/mark.svg \'Icon title\')',
    );

    expect(document.blocks, hasLength(2));
    final cover = document.blocks[0] as MarkdownImageBlock;
    expect(cover.alt, 'cover');
    expect(cover.source, 'assets/cover image.png');
    expect(cover.title, 'Cover title');
    final icon = document.blocks[1] as MarkdownImageBlock;
    expect(icon.source, 'icons/mark.svg');
    expect(icon.title, 'Icon title');
  });

  test(
    'parses inline images in paragraphs while preserving standalone image blocks',
    () {
      final document = parser.parse(
        'Before ![inline](inline.png) after\n\n![block](block.png)',
      );

      final paragraph = document.blocks.first as MarkdownParagraph;
      expect(paragraph.children, hasLength(3));
      expect(paragraph.children[1], isA<MarkdownInlineImage>());
      expect(
        (paragraph.children[1] as MarkdownInlineImage).source,
        'inline.png',
      );
      expect(document.blocks.last, isA<MarkdownImageBlock>());
    },
  );

  test(
    'parses fenced code and diagram blocks without parsing their contents',
    () {
      final document = parser.parse(
        '```dart title=demo\n# stays code\nprint("hello");\n````\n'
        '~~~sequence\nAlice->Bob: Hi\n~~~\n'
        '```flowchart\nA-->B\n```\n'
        '```\nunclosed code',
      );

      expect(document.blocks, hasLength(4));
      final code = document.blocks[0] as MarkdownFencedCodeBlock;
      expect(code.language, 'dart');
      expect(code.code, '# stays code\nprint("hello");');
      expect(
        (document.blocks[1] as MarkdownSequenceDiagramBlock).source,
        'Alice->Bob: Hi',
      );
      expect(
        (document.blocks[2] as MarkdownFlowchartDiagramBlock).source,
        'A-->B',
      );
      final unterminated = document.blocks[3] as MarkdownFencedCodeBlock;
      expect(unterminated.language, isNull);
      expect(unterminated.code, 'unclosed code');
    },
  );

  test('normalizes line endings and handles empty or blank-only input', () {
    expect(parser.parse('').blocks, isEmpty);
    expect(parser.parse(' \n\t\n').blocks, isEmpty);

    final document = parser.parse('##A\r\n\r\nB\rC');
    expect(document.blocks, hasLength(2));
    expect((document.blocks[0] as MarkdownHeading).level, 2);
    expect(
      ((document.blocks[1] as MarkdownParagraph).children.single
              as MarkdownText)
          .value,
      'B\nC',
    );
  });

  test('parses inline syntax while preserving unsupported block syntax', () {
    final document = parser.parse(
      '####### not a heading\n- list\ntext\n\n**bold** and [link](url)',
    );
    expect(document.blocks, hasLength(4));
    expect(document.blocks.first, isA<MarkdownParagraph>());
    expect(
      ((document.blocks.first as MarkdownParagraph).children.single
              as MarkdownText)
          .value,
      '####### not a heading',
    );
    expect(document.blocks[1], isA<MarkdownListBlock>());
    expect(document.blocks[2], isA<MarkdownParagraph>());
    final inlineParagraph = document.blocks[3] as MarkdownParagraph;
    expect(inlineParagraph.children.first, isA<MarkdownBold>());
    expect(inlineParagraph.children[2], isA<MarkdownLink>());
  });

  test(
    'accepts headings without a separator space and retains spaced headings',
    () {
      final document = parser.parse('#tulsi\n\n# tulasi');

      expect(document.blocks, hasLength(2));
      expect(
        ((document.blocks[0] as MarkdownHeading).children.single
                as MarkdownText)
            .value,
        'tulsi',
      );
      expect(
        ((document.blocks[1] as MarkdownHeading).children.single
                as MarkdownText)
            .value,
        'tulasi',
      );
    },
  );
}
