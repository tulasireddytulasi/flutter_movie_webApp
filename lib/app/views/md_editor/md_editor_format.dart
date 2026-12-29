import 'dart:math' as math;

import 'md_editor_document.dart';

enum MdEditorFormat {
  bold,
  italic,
  inlineCode,
  heading1,
  heading2,
  heading3,
  heading4,
  heading5,
  heading6,
  link,
  image,
}

final class MdEditorFormatter {
  static MdEditorDocument apply(
    MdEditorDocument document,
    MdEditorFormat format,
  ) {
    final hasSelection =
        document.selectionBase >= 0 && document.selectionExtent >= 0;
    final start = hasSelection
        ? math.min(document.selectionBase, document.selectionExtent)
        : document.text.length;
    final end = hasSelection
        ? math.max(document.selectionBase, document.selectionExtent)
        : document.text.length;
    final selected = document.text.substring(start, end);

    final headingLevel = switch (format) {
      MdEditorFormat.heading1 => 1,
      MdEditorFormat.heading2 => 2,
      MdEditorFormat.heading3 => 3,
      MdEditorFormat.heading4 => 4,
      MdEditorFormat.heading5 => 5,
      MdEditorFormat.heading6 => 6,
      _ => null,
    };
    if (headingLevel != null) {
      return _heading(document, start, end, headingLevel);
    }

    final placeholder = switch (format) {
      MdEditorFormat.bold => 'bold text',
      MdEditorFormat.italic => 'italic text',
      MdEditorFormat.inlineCode => 'code',
      MdEditorFormat.link => 'link text',
      MdEditorFormat.image => 'alt text',
      _ => throw StateError('Heading formats must be handled as line prefixes'),
    };
    final content = selected.isEmpty ? placeholder : selected;
    final (prefix, suffix) = switch (format) {
      MdEditorFormat.bold => ('**', '**'),
      MdEditorFormat.italic => ('*', '*'),
      MdEditorFormat.inlineCode => _codeDelimiters(content),
      MdEditorFormat.link => ('[', '](https://example.com)'),
      MdEditorFormat.image => ('![', '](https://example.com/image.png)'),
      _ => throw StateError('Heading formats must be handled as line prefixes'),
    };
    final replacement = '$prefix$content$suffix';
    var selectionStart = start + prefix.length;
    var selectionEnd = selectionStart + content.length;
    if (selected.isNotEmpty &&
        (format == MdEditorFormat.link || format == MdEditorFormat.image)) {
      selectionStart = selectionEnd + 2;
      selectionEnd = start + replacement.length - 1;
    }

    return MdEditorDocument(
      text: document.text.replaceRange(start, end, replacement),
      selectionBase: selectionStart,
      selectionExtent: selectionEnd,
    );
  }

  static (String, String) _codeDelimiters(String content) {
    final runs = RegExp(r'`+').allMatches(content);
    final longest = runs.fold(
      0,
      (length, match) => math.max(length, match.end - match.start),
    );
    final delimiter = '`' * (longest + 1);
    final pad =
        content.startsWith('`') ||
        content.endsWith('`') ||
        (content.startsWith(' ') &&
            content.endsWith(' ') &&
            content.trim().isNotEmpty);
    return pad ? ('$delimiter ', ' $delimiter') : (delimiter, delimiter);
  }

  static MdEditorDocument _heading(
    MdEditorDocument document,
    int start,
    int end,
    int level,
  ) {
    final lineStart = start == 0
        ? 0
        : document.text.lastIndexOf('\n', start - 1) + 1;
    final lastOffset = end > start && document.text[end - 1] == '\n'
        ? end - 1
        : end;
    final nextBreak = document.text.indexOf('\n', lastOffset);
    final lineEnd = nextBreak == -1 ? document.text.length : nextBreak;
    final region = document.text.substring(lineStart, lineEnd);
    final prefix = '${'#' * level} ';

    if (region.isEmpty) {
      return MdEditorDocument(
        text: document.text.replaceRange(
          lineStart,
          lineEnd,
          '${prefix}Heading',
        ),
        selectionBase: lineStart + prefix.length,
        selectionExtent: lineStart + prefix.length + 'Heading'.length,
      );
    }

    final lines = region.split('\n');
    final oldPrefixes = <int>[];
    final formatted = <String>[];
    for (final line in lines) {
      final oldPrefix =
          RegExp(r'^ {0,3}#{1,6}(?:[ \t]+|$)').firstMatch(line)?.end ?? 0;
      oldPrefixes.add(oldPrefix);
      formatted.add('$prefix${line.substring(oldPrefix)}');
    }

    int mapOffset(int offset) {
      var remaining = offset - lineStart;
      var mapped = lineStart;
      for (var index = 0; index < lines.length; index++) {
        if (remaining <= lines[index].length) {
          return mapped +
              prefix.length +
              (remaining - oldPrefixes[index]).clamp(
                0,
                lines[index].length - oldPrefixes[index],
              );
        }
        remaining -= lines[index].length + 1;
        mapped += formatted[index].length + 1;
      }
      return mapped;
    }

    return MdEditorDocument(
      text: document.text.replaceRange(
        lineStart,
        lineEnd,
        formatted.join('\n'),
      ),
      selectionBase: mapOffset(
        document.selectionBase < 0 ? start : document.selectionBase,
      ),
      selectionExtent: mapOffset(
        document.selectionExtent < 0 ? end : document.selectionExtent,
      ),
    );
  }
}
