import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_inline_parser.dart';

void main() {
  const parser = MarkdownInlineParser();

  test('preserves ordinary text and unescapes Markdown punctuation', () {
    final nodes = parser.parse(r'plain 🙂 text \*literal\*');

    expect(nodes, hasLength(1));
    expect((nodes.single as MarkdownText).value, 'plain 🙂 text *literal*');
  });

  test('parses nested bold and italic with both delimiter styles', () {
    final nodes = parser.parse('**bold *nested* text** and _italic_');

    expect(nodes, hasLength(3));
    final bold = nodes[0] as MarkdownBold;
    expect((bold.children[0] as MarkdownText).value, 'bold ');
    expect(bold.children[1], isA<MarkdownItalic>());
    expect((bold.children[2] as MarkdownText).value, ' text');
    expect((nodes[1] as MarkdownText).value, ' and ');
    expect((nodes[2] as MarkdownItalic).children.single, isA<MarkdownText>());
    expect(
      ((nodes[2] as MarkdownItalic).children.single as MarkdownText).value,
      'italic',
    );
  });

  test(
    'parses links and images with nested labels, destinations and titles',
    () {
      final nodes = parser.parse(
        '[**read** more](https://example.com/a_(b) "Reference") '
        '![cover](<images/cover art.png> \'Cover\')',
      );

      expect(nodes, hasLength(3));
      final link = nodes[0] as MarkdownLink;
      expect(link.destination, 'https://example.com/a_(b)');
      expect(link.title, 'Reference');
      expect(link.children.first, isA<MarkdownBold>());
      expect((nodes[1] as MarkdownText).value, ' ');
      final image = nodes[2] as MarkdownInlineImage;
      expect(image.alt, 'cover');
      expect(image.source, 'images/cover art.png');
      expect(image.title, 'Cover');
    },
  );

  test('parses custom inline style attributes and nested formatting', () {
    final nodes = parser.parse(
      '[red *text*]{color=#E91E63, size=24, weight=bold, '
      'font=monospace, bg=#FFF3CD}',
    );

    expect(nodes, hasLength(1));
    final styled = nodes.single as MarkdownStyledText;
    expect(styled.style.color, '#E91E63');
    expect(styled.style.size, 24);
    expect(styled.style.weight, MarkdownFontWeight.bold);
    expect(styled.style.fontFamily, 'monospace');
    expect(styled.style.backgroundColor, '#FFF3CD');
    expect(styled.children, hasLength(2));
    expect(styled.children[1], isA<MarkdownItalic>());
  });

  test('handles code spans with variable backtick runs and line breaks', () {
    final nodes = parser.parse(
      '`code` and `` `with` ticks `` and `multi\nline`',
    );

    expect(nodes.whereType<MarkdownInlineCode>().map((node) => node.code), [
      'code',
      '`with` ticks',
      'multi line',
    ]);
  });

  test('leaves unmatched and malformed constructs as literal text', () {
    final nodes = parser.parse(
      '**unfinished and `unfinished and [link]( ) and '
      '[style]{size=not-a-number}',
    );

    expect(nodes, hasLength(1));
    expect(
      (nodes.single as MarkdownText).value,
      '**unfinished and `unfinished and [link]( ) and '
      '[style]{size=not-a-number}',
    );
  });

  test('does not parse intraword underscores as emphasis', () {
    final nodes = parser.parse('under_score and *emphasis*');

    expect(nodes, hasLength(2));
    expect((nodes[0] as MarkdownText).value, 'under_score and ');
    expect(
      ((nodes[1] as MarkdownItalic).children.single as MarkdownText).value,
      'emphasis',
    );
  });
}
