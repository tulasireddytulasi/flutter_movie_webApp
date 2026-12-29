import 'package:flutter/material.dart';

import 'markdown_ast.dart';

class MarkdownPreview extends StatelessWidget {
  const MarkdownPreview({
    super.key,
    required this.document,
    this.onLinkTap,
    this.header,
  });

  final MarkdownDocument document;
  final ValueChanged<String>? onLinkTap;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    if (document.blocks.isEmpty && header == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Your Markdown preview will appear here as you write.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final blocks = [
      if (document.blocks.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your Markdown preview will appear here as you write.',
            textAlign: TextAlign.center,
          ),
        ),
      for (final block in document.blocks)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _BlockView(block: block, onLinkTap: onLinkTap),
        ),
    ];
    if (header != null) {
      final colors = Theme.of(context).colorScheme;
      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: blocks.length + 2,
        itemBuilder: (context, index) {
          final isHeader = index == 0;
          final isEnd = index == blocks.length + 1;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Container(
                key: ValueKey('blog-preview-section-$index'),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(
                    left: BorderSide(color: colors.outlineVariant),
                    right: BorderSide(color: colors.outlineVariant),
                    top: isHeader
                        ? BorderSide(color: colors.outlineVariant)
                        : BorderSide.none,
                    bottom: isEnd
                        ? BorderSide(color: colors.outlineVariant)
                        : BorderSide.none,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: isHeader ? const Radius.circular(12) : Radius.zero,
                    bottom: isEnd ? const Radius.circular(12) : Radius.zero,
                  ),
                ),
                child: isHeader
                    ? header!
                    : isEnd
                    ? const SizedBox(height: 4, width: double.infinity)
                    : Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          index == 1 ? 20 : 0,
                          20,
                          0,
                        ),
                        child: blocks[index - 1],
                      ),
              ),
            ),
          );
        },
      );
    }

    return ListView(padding: const EdgeInsets.all(24), children: blocks);
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({required this.block, this.onLinkTap});

  final MarkdownBlock block;
  final ValueChanged<String>? onLinkTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return switch (block) {
      MarkdownHeading(:final level, :final children) => Text.rich(
        TextSpan(
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: _headingSize(level),
            fontWeight: FontWeight.bold,
          ),
          children: _inlineSpans(context, children, onLinkTap),
        ),
      ),
      MarkdownParagraph(:final children) => Text.rich(
        TextSpan(
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
          children: _inlineSpans(context, children, onLinkTap),
        ),
      ),
      MarkdownBlockquote(:final blocks) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border(left: BorderSide(color: colors.primary, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final child in blocks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _BlockView(block: child, onLinkTap: onLinkTap),
              ),
          ],
        ),
      ),
      MarkdownListBlock(:final isOrdered, :final startNumber, :final items) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < items.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        isOrdered ? '${startNumber + index}.' : '\u2022',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final child in items[index].blocks)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: _BlockView(
                                block: child,
                                onLinkTap: onLinkTap,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      MarkdownFencedCodeBlock(:final language, :final code) => _CodeBlock(
        language: language,
        code: code,
      ),
      MarkdownSequenceDiagramBlock(:final source) => _CodeBlock(
        language: 'sequence',
        code: source,
      ),
      MarkdownFlowchartDiagramBlock(:final source) => _CodeBlock(
        language: 'flowchart',
        code: source,
      ),
      MarkdownImageBlock(:final alt, :final source) => MarkdownNetworkImage(
        source: source,
        alt: alt,
      ),
    };
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, this.language});

  final String code;
  final String? language;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (language != null) ...[
            Text(
              language!,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              code,
              style: TextStyle(
                fontFamily: 'monospace',
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MarkdownNetworkImage extends StatelessWidget {
  const MarkdownNetworkImage({
    super.key,
    required this.source,
    required this.alt,
    this.cover = false,
  });

  final String source;
  final String alt;
  final bool cover;

  @override
  Widget build(BuildContext context) {
    final parsedUri = Uri.tryParse(source);
    final uri = parsedUri == null ? null : _imageRequestUri(parsedUri);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return cover
          ? AspectRatio(aspectRatio: 16 / 9, child: _placeholder(context))
          : _placeholder(context);
    }

    final requestUrl = uri.toString();
    final image = Image.network(
      requestUrl,
      fit: cover ? BoxFit.cover : BoxFit.contain,
      alignment: cover ? Alignment.center : Alignment.centerLeft,
      width: cover ? double.infinity : null,
      height: cover ? double.infinity : null,
      semanticLabel: alt.isEmpty ? null : alt,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final indicator = Center(
          child: CircularProgressIndicator(
            value: progress.expectedTotalBytes == null
                ? null
                : progress.cumulativeBytesLoaded / progress.expectedTotalBytes!,
          ),
        );
        return cover ? indicator : SizedBox(height: 120, child: indicator);
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
    if (cover) {
      return AspectRatio(aspectRatio: 16 / 9, child: image);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360, maxWidth: 720),
      child: image,
    );
  }

  Widget _placeholder(BuildContext context) {
    final theme = Theme.of(context);
    if (cover) {
      final label = 'Image unavailable: ${alt.isEmpty ? source : alt}';
      return Tooltip(
        message: label,
        child: Semantics(
          label: label,
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerLow,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Icon(
                  Icons.broken_image_outlined,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              alt.isEmpty ? source : alt,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

Uri _imageRequestUri(Uri uri) {
  if (uri.host.toLowerCase() != 'images.unsplash.com' ||
      uri.queryParameters['auto'] != 'format') {
    return uri;
  }

  final parameters = Map<String, String>.of(uri.queryParameters)
    ..remove('auto')
    ..['fm'] = 'jpg';
  return uri.replace(queryParameters: parameters);
}

List<InlineSpan> _inlineSpans(
  BuildContext context,
  Iterable<MarkdownInline> nodes,
  ValueChanged<String>? onLinkTap,
) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  return [
    for (final node in nodes)
      switch (node) {
        MarkdownText(:final value) => TextSpan(text: value),
        MarkdownBold(:final children) => TextSpan(
          style: const TextStyle(fontWeight: FontWeight.bold),
          children: _inlineSpans(context, children, onLinkTap),
        ),
        MarkdownItalic(:final children) => TextSpan(
          style: const TextStyle(fontStyle: FontStyle.italic),
          children: _inlineSpans(context, children, onLinkTap),
        ),
        MarkdownInlineCode(:final code) => TextSpan(
          text: code,
          style: TextStyle(
            fontFamily: 'monospace',
            backgroundColor: colors.surfaceContainerHighest,
          ),
        ),
        MarkdownLink(:final children, :final destination, :final title) =>
          onLinkTap == null
              ? TextSpan(
                  children: _inlineSpans(context, children, onLinkTap),
                  style: TextStyle(
                    color: colors.primary,
                    decoration: TextDecoration.underline,
                  ),
                )
              : WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Semantics(
                    link: true,
                    label: title ?? destination,
                    onTap: () => onLinkTap(destination),
                    child: InkWell(
                      onTap: () => onLinkTap(destination),
                      mouseCursor: SystemMouseCursors.click,
                      child: Text.rich(
                        TextSpan(
                          children: _inlineSpans(context, children, onLinkTap),
                          style: TextStyle(
                            color: colors.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        MarkdownInlineImage(:final alt, :final source) => WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: MarkdownNetworkImage(source: source, alt: alt),
        ),
        MarkdownStyledText(:final children, :final style) => TextSpan(
          style: TextStyle(
            color: _parseColor(style.color),
            fontSize: style.size,
            fontWeight: switch (style.weight) {
              MarkdownFontWeight.normal => FontWeight.normal,
              MarkdownFontWeight.bold => FontWeight.bold,
              null => null,
            },
            fontFamily: style.fontFamily,
            backgroundColor: _parseColor(style.backgroundColor),
          ),
          children: _inlineSpans(context, children, onLinkTap),
        ),
      },
  ];
}

double _headingSize(int level) => switch (level) {
  1 => 32,
  2 => 28,
  3 => 24,
  4 => 20,
  5 => 18,
  _ => 16,
};

Color? _parseColor(String? value) {
  if (value == null || !value.startsWith('#')) return null;
  final hex = value.substring(1);
  if (hex.length != 6 && hex.length != 8) return null;
  final parsed = int.tryParse(hex, radix: 16);
  if (parsed == null) return null;
  return Color(hex.length == 6 ? 0xFF000000 | parsed : parsed);
}
