import 'markdown_ast.dart';
import 'markdown_inline_parser.dart';

final class MarkdownBlockParser {
  const MarkdownBlockParser({this.inlineParser = const MarkdownInlineParser()});

  final MarkdownInlineParser inlineParser;

  MarkdownDocument parse(String source) {
    final normalized = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return _BlockReader(normalized.split('\n'), inlineParser).parse();
  }
}

final class _BlockReader {
  _BlockReader(this._lines, this._inlineParser);

  static final _fenceStart = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');
  static final _heading = RegExp(r'^ {0,3}(#{1,6})(?:[ \t]+(.*?)|[ \t]*)$');
  static final _quote = RegExp(r'^ {0,3}> ?(.*)$');
  static final _image = RegExp(r'^ {0,3}!\[([^\]]*)\]\((.*)\)[ \t]*$');
  static final _imageDestination = RegExp(
    r'''^(<[^>]*>|[^ \t]+)(?:[ \t]+(?:"([^"]*)"|'([^']*)'))?$''',
  );
  static final _listMarker = RegExp(
    r'^( *)([-+*]|\d+[.)])(?:[ \t]+(.*)|[ \t]*)$',
  );

  final List<String> _lines;
  final MarkdownInlineParser _inlineParser;
  var _offset = 0;

  MarkdownDocument parse() => MarkdownDocument(blocks: _readBlocks());

  List<MarkdownBlock> _readBlocks() {
    final blocks = <MarkdownBlock>[];
    while (_offset < _lines.length) {
      if (_isBlank(_lines[_offset])) {
        _offset++;
        continue;
      }

      final fence = _fenceStart.firstMatch(_lines[_offset]);
      if (fence != null) {
        blocks.add(_readFence(fence));
        continue;
      }

      final heading = _heading.firstMatch(_lines[_offset]);
      if (heading != null) {
        blocks.add(_readHeading(heading));
        continue;
      }

      if (_quote.hasMatch(_lines[_offset])) {
        blocks.add(_readQuote());
        continue;
      }

      final marker = _listMarker.firstMatch(_lines[_offset]);
      if (marker != null) {
        blocks.add(_readList(marker));
        continue;
      }

      final image = _readImage(_lines[_offset]);
      if (image != null) {
        blocks.add(image);
        _offset++;
        continue;
      }

      blocks.add(_readParagraph());
    }
    return blocks;
  }

  MarkdownBlock _readFence(RegExpMatch opening) {
    _offset++;
    final fence = opening.group(1)!;
    final marker = fence[0];
    final info = opening.group(2)!.trim();
    final language = info.isEmpty ? null : info.split(RegExp(r'\s+')).first;
    final codeLines = <String>[];
    final closingFence = RegExp(
      '^ {0,3}${RegExp.escape(marker)}{${fence.length},}[ \\t]*\$',
    );

    while (_offset < _lines.length && !closingFence.hasMatch(_lines[_offset])) {
      codeLines.add(_lines[_offset]);
      _offset++;
    }
    if (_offset < _lines.length) _offset++;
    final code = codeLines.join('\n');

    return switch (language?.toLowerCase()) {
      'sequence' => MarkdownSequenceDiagramBlock(source: code),
      'flowchart' => MarkdownFlowchartDiagramBlock(source: code),
      _ => MarkdownFencedCodeBlock(language: language, code: code),
    };
  }

  MarkdownHeading _readHeading(RegExpMatch match) {
    _offset++;
    var content = match.group(2) ?? '';
    content = content.replaceFirst(RegExp(r'[ \t]+#+[ \t]*$'), '');
    return MarkdownHeading(
      level: match.group(1)!.length,
      children: _inlineParser.parse(content),
    );
  }

  MarkdownBlockquote _readQuote() {
    final quotedLines = <String>[];
    while (_offset < _lines.length) {
      final match = _quote.firstMatch(_lines[_offset]);
      if (match == null) break;
      quotedLines.add(match.group(1)!);
      _offset++;
    }
    return MarkdownBlockquote(
      blocks: _BlockReader(quotedLines, _inlineParser).parse().blocks,
    );
  }

  MarkdownListBlock _readList(RegExpMatch firstMarker) {
    final baseIndent = firstMarker.group(1)!.length;
    final ordered = _isOrdered(firstMarker.group(2)!);
    final startNumber = ordered
        ? int.tryParse(
                firstMarker
                    .group(2)!
                    .substring(0, firstMarker.group(2)!.length - 1),
              ) ??
              1
        : 1;
    final items = <MarkdownListItem>[];
    var marker = firstMarker;

    while (true) {
      final contentIndent =
          baseIndent + marker.group(2)!.length + _separatorWidth(marker);
      final itemLines = <String>[marker.group(3) ?? ''];
      _offset++;

      while (_offset < _lines.length) {
        final line = _lines[_offset];
        final nextMarker = _listMarker.firstMatch(line);
        if (nextMarker != null) {
          final indent = nextMarker.group(1)!.length;
          if (indent < baseIndent) break;
          if (indent == baseIndent) {
            if (_isOrdered(nextMarker.group(2)!) == ordered) break;
            break;
          }
        }

        if (_isBlank(line)) {
          final nextContent = _nextNonBlank(_offset + 1);
          if (nextContent == null) break;
          final followingMarker = _listMarker.firstMatch(_lines[nextContent]);
          if (followingMarker != null &&
              followingMarker.group(1)!.length == baseIndent) {
            _offset = nextContent;
            break;
          }
          if (_leadingSpaces(_lines[nextContent]) <= baseIndent) break;
          itemLines.add('');
          _offset++;
          continue;
        }

        final indentation = _leadingSpaces(line);
        if (indentation <= baseIndent) break;
        final remove = contentIndent.clamp(0, line.length);
        itemLines.add(line.substring(remove));
        _offset++;
      }

      items.add(
        MarkdownListItem(
          blocks: _BlockReader(itemLines, _inlineParser).parse().blocks,
        ),
      );
      if (_offset >= _lines.length) break;

      final nextMarker = _listMarker.firstMatch(_lines[_offset]);
      if (nextMarker == null ||
          nextMarker.group(1)!.length != baseIndent ||
          _isOrdered(nextMarker.group(2)!) != ordered) {
        break;
      }
      marker = nextMarker;
    }

    return MarkdownListBlock(
      isOrdered: ordered,
      startNumber: startNumber,
      items: items,
    );
  }

  MarkdownImageBlock? _readImage(String line) {
    final match = _image.firstMatch(line);
    if (match == null) return null;
    final destination = _imageDestination.firstMatch(match.group(2)!.trim());
    if (destination == null) return null;
    var source = destination.group(1)!;
    if (source.startsWith('<') && source.endsWith('>')) {
      source = source.substring(1, source.length - 1);
    }
    return MarkdownImageBlock(
      alt: match.group(1)!,
      source: source,
      title: destination.group(2) ?? destination.group(3),
    );
  }

  MarkdownParagraph _readParagraph() {
    final lines = <String>[];
    while (_offset < _lines.length && !_isBlank(_lines[_offset])) {
      if (lines.isNotEmpty && _startsBlock(_lines[_offset])) break;
      lines.add(_lines[_offset].trim());
      _offset++;
    }
    return MarkdownParagraph(children: _inlineParser.parse(lines.join('\n')));
  }

  bool _startsBlock(String line) =>
      _fenceStart.hasMatch(line) ||
      _heading.hasMatch(line) ||
      _quote.hasMatch(line) ||
      _listMarker.hasMatch(line) ||
      _readImage(line) != null;

  int? _nextNonBlank(int start) {
    for (var index = start; index < _lines.length; index++) {
      if (!_isBlank(_lines[index])) return index;
    }
    return null;
  }

  static bool _isOrdered(String marker) =>
      RegExp(r'^\d+[.)]$').hasMatch(marker);

  static int _separatorWidth(RegExpMatch marker) {
    final line = marker.input;
    final markerEnd =
        marker.start + marker.group(1)!.length + marker.group(2)!.length;
    var width = 0;
    while (markerEnd + width < line.length) {
      final character = line.codeUnitAt(markerEnd + width);
      if (character != 9 && character != 32) break;
      width++;
    }
    return width == 0 ? 1 : width;
  }

  static int _leadingSpaces(String line) =>
      line.length - line.trimLeft().length;

  static bool _isBlank(String line) => line.trim().isEmpty;
}
