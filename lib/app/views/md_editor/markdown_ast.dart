sealed class MarkdownNode {
  const MarkdownNode();
}

sealed class MarkdownBlock extends MarkdownNode {
  const MarkdownBlock();
}

sealed class MarkdownInline extends MarkdownNode {
  const MarkdownInline();
}

final class MarkdownDocument {
  MarkdownDocument({required Iterable<MarkdownBlock> blocks})
    : blocks = List<MarkdownBlock>.unmodifiable(blocks);

  final List<MarkdownBlock> blocks;
}

final class MarkdownHeading extends MarkdownBlock {
  MarkdownHeading({
    required this.level,
    required Iterable<MarkdownInline> children,
  }) : children = List<MarkdownInline>.unmodifiable(children) {
    if (level < 1 || level > 6) {
      throw RangeError.range(level, 1, 6, 'level');
    }
  }

  final int level;
  final List<MarkdownInline> children;
}

final class MarkdownParagraph extends MarkdownBlock {
  MarkdownParagraph({required Iterable<MarkdownInline> children})
    : children = List<MarkdownInline>.unmodifiable(children);

  final List<MarkdownInline> children;
}

final class MarkdownBlockquote extends MarkdownBlock {
  MarkdownBlockquote({required Iterable<MarkdownBlock> blocks})
    : blocks = List<MarkdownBlock>.unmodifiable(blocks);

  final List<MarkdownBlock> blocks;
}

final class MarkdownListBlock extends MarkdownBlock {
  MarkdownListBlock({
    required this.isOrdered,
    required Iterable<MarkdownListItem> items,
    this.startNumber = 1,
  }) : items = List<MarkdownListItem>.unmodifiable(items) {
    if (startNumber < 1) {
      throw RangeError.value(startNumber, 'startNumber', 'Must be positive');
    }
  }

  final bool isOrdered;
  final int startNumber;
  final List<MarkdownListItem> items;
}

final class MarkdownListItem {
  MarkdownListItem({required Iterable<MarkdownBlock> blocks})
    : blocks = List<MarkdownBlock>.unmodifiable(blocks);

  final List<MarkdownBlock> blocks;
}

final class MarkdownFencedCodeBlock extends MarkdownBlock {
  const MarkdownFencedCodeBlock({this.language, required this.code});

  final String? language;
  final String code;
}

final class MarkdownImageBlock extends MarkdownBlock {
  const MarkdownImageBlock({
    required this.alt,
    required this.source,
    this.title,
  });

  final String alt;
  final String source;
  final String? title;
}

final class MarkdownSequenceDiagramBlock extends MarkdownBlock {
  const MarkdownSequenceDiagramBlock({required this.source});

  final String source;
}

final class MarkdownFlowchartDiagramBlock extends MarkdownBlock {
  const MarkdownFlowchartDiagramBlock({required this.source});

  final String source;
}

final class MarkdownText extends MarkdownInline {
  const MarkdownText(this.value);

  final String value;
}

final class MarkdownBold extends MarkdownInline {
  MarkdownBold({required Iterable<MarkdownInline> children})
    : children = List<MarkdownInline>.unmodifiable(children);

  final List<MarkdownInline> children;
}

final class MarkdownItalic extends MarkdownInline {
  MarkdownItalic({required Iterable<MarkdownInline> children})
    : children = List<MarkdownInline>.unmodifiable(children);

  final List<MarkdownInline> children;
}

final class MarkdownInlineCode extends MarkdownInline {
  const MarkdownInlineCode(this.code);

  final String code;
}

final class MarkdownLink extends MarkdownInline {
  MarkdownLink({
    required Iterable<MarkdownInline> children,
    required this.destination,
    this.title,
  }) : children = List<MarkdownInline>.unmodifiable(children);

  final List<MarkdownInline> children;
  final String destination;
  final String? title;
}

final class MarkdownInlineImage extends MarkdownInline {
  const MarkdownInlineImage({
    required this.alt,
    required this.source,
    this.title,
  });

  final String alt;
  final String source;
  final String? title;
}

enum MarkdownFontWeight { normal, bold }

final class MarkdownInlineStyle {
  MarkdownInlineStyle({
    this.color,
    double? size,
    this.weight,
    this.fontFamily,
    this.backgroundColor,
  }) : size = size {
    if (size != null && (!size.isFinite || size <= 0)) {
      throw RangeError.value(size, 'size', 'Must be a finite positive value');
    }
  }

  final String? color;
  final double? size;
  final MarkdownFontWeight? weight;
  final String? fontFamily;
  final String? backgroundColor;
}

final class MarkdownStyledText extends MarkdownInline {
  MarkdownStyledText({
    required Iterable<MarkdownInline> children,
    required this.style,
  }) : children = List<MarkdownInline>.unmodifiable(children);

  final List<MarkdownInline> children;
  final MarkdownInlineStyle style;
}
