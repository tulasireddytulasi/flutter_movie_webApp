import 'markdown_ast.dart';

final class MarkdownInlineParser {
  const MarkdownInlineParser();

  List<MarkdownInline> parse(String source) => _InlineReader(source).parse();
}

final class _InlineReader {
  _InlineReader(this._source);

  static final _linkTarget = RegExp(
    r'''^(?:<([^>]*)>|((?:\\.|[^ \t])+))(?:[ \t]+(?:"([^"]*)"|'([^']*)'|\(([^)]*)\)))?$''',
  );

  final String _source;
  final _text = StringBuffer();
  final _nodes = <MarkdownInline>[];
  var _offset = 0;

  List<MarkdownInline> parse() {
    while (_offset < _source.length) {
      final escaped = _readEscape();
      if (escaped) continue;

      final imageOrLink = _readLinkOrImage();
      if (imageOrLink != null) {
        _appendNode(imageOrLink.node);
        _offset = imageOrLink.end;
        continue;
      }

      final code = _readCodeSpan();
      if (code != null) {
        _appendNode(code.node);
        _offset = code.end;
        continue;
      }

      final emphasis = _readEmphasis();
      if (emphasis != null) {
        _appendNode(emphasis.node);
        _offset = emphasis.end;
        continue;
      }

      _text.write(_source[_offset]);
      _offset++;
    }

    _flushText();
    return List<MarkdownInline>.unmodifiable(_nodes);
  }

  bool _readEscape() {
    if (_source[_offset] != r'\' || _offset + 1 >= _source.length) {
      return false;
    }
    final escaped = _source[_offset + 1];
    if (!r'\`*_{}[]()#+-.!>'.contains(escaped)) return false;
    _text.write(escaped);
    _offset += 2;
    return true;
  }

  _InlineResult? _readLinkOrImage() {
    final isImage = _source.startsWith('![', _offset);
    if (!isImage && _source[_offset] != '[') return null;

    final openingBracket = _offset + (isImage ? 1 : 0);
    final closingBracket = _findMatching(openingBracket, '[', ']');
    if (closingBracket == null) return null;

    final label = _source.substring(openingBracket + 1, closingBracket);
    final following = closingBracket + 1;
    if (following < _source.length && _source[following] == '(') {
      final closingParen = _findMatching(following, '(', ')');
      if (closingParen == null) return null;
      final target = _parseLinkTarget(
        _source.substring(following + 1, closingParen),
      );
      if (target == null) return null;

      final node = isImage
          ? MarkdownInlineImage(
              alt: _unescape(label),
              source: target.destination,
              title: target.title,
            )
          : MarkdownLink(
              children: MarkdownInlineParser().parse(label),
              destination: target.destination,
              title: target.title,
            );
      return _InlineResult(node, closingParen + 1);
    }

    if (!isImage && following < _source.length && _source[following] == '{') {
      final closingBrace = _findMatching(following, '{', '}');
      if (closingBrace == null) return null;
      final style = _parseStyle(_source.substring(following + 1, closingBrace));
      if (style == null) return null;
      return _InlineResult(
        MarkdownStyledText(
          children: MarkdownInlineParser().parse(label),
          style: style,
        ),
        closingBrace + 1,
      );
    }
    return null;
  }

  _InlineResult? _readCodeSpan() {
    if (_source[_offset] != '`') return null;
    final delimiterLength = _runLength(_offset, '`');
    final closing = _findCodeDelimiter(
      _offset + delimiterLength,
      delimiterLength,
    );
    if (closing == null) return null;
    var code = _source.substring(_offset + delimiterLength, closing);
    code = code.replaceAll(RegExp(r'[\r\n]'), ' ');
    if (code.length >= 2 &&
        code.startsWith(' ') &&
        code.endsWith(' ') &&
        code.trim().isNotEmpty) {
      code = code.substring(1, code.length - 1);
    }
    return _InlineResult(MarkdownInlineCode(code), closing + delimiterLength);
  }

  _InlineResult? _readEmphasis() {
    final character = _source[_offset];
    if (character != '*' && character != '_') return null;
    final delimiterLength = _runLength(_offset, character);
    if (delimiterLength > 2) return null;
    if (character == '_' && _isWordCharacter(_charAt(_offset - 1))) {
      return null;
    }
    final delimiter = character * delimiterLength;
    final closing = _findEmphasisDelimiter(
      _offset + delimiterLength,
      delimiter,
    );
    if (closing == null || closing == _offset + delimiterLength) return null;
    final content = _source.substring(_offset + delimiterLength, closing);
    if (content.trim().isEmpty ||
        content.startsWith(' ') ||
        content.endsWith(' ')) {
      return null;
    }
    if (character == '_' &&
        _isWordCharacter(_charAt(closing + delimiterLength))) {
      return null;
    }
    final children = MarkdownInlineParser().parse(content);
    final node = delimiterLength == 2
        ? MarkdownBold(children: children)
        : MarkdownItalic(children: children);
    return _InlineResult(node, closing + delimiterLength);
  }

  int? _findMatching(int opening, String open, String close) {
    var depth = 1;
    for (var index = opening + 1; index < _source.length; index++) {
      if (_source[index] == r'\' && index + 1 < _source.length) {
        index++;
        continue;
      }
      if (_source[index] == open) {
        depth++;
      } else if (_source[index] == close && --depth == 0) {
        return index;
      }
    }
    return null;
  }

  int? _findCodeDelimiter(int start, int length) {
    for (var index = start; index < _source.length;) {
      if (_source[index] != '`') {
        index++;
        continue;
      }
      final runLength = _runLength(index, '`');
      if (runLength == length) return index;
      index += runLength;
    }
    return null;
  }

  int? _findEmphasisDelimiter(int start, String delimiter) {
    for (var index = start; index < _source.length;) {
      if (_source[index] == r'\') {
        index += index + 1 < _source.length ? 2 : 1;
        continue;
      }
      if (_source[index] != delimiter[0]) {
        index++;
        continue;
      }
      final runLength = _runLength(index, delimiter[0]);
      if (runLength == delimiter.length) return index;
      index += runLength;
    }
    return null;
  }

  _LinkTarget? _parseLinkTarget(String rawTarget) {
    final match = _linkTarget.firstMatch(rawTarget.trim());
    if (match == null) return null;
    final destination = _unescape(match.group(1) ?? match.group(2) ?? '');
    if (destination.isEmpty) return null;
    return _LinkTarget(
      destination,
      match.group(3) ?? match.group(4) ?? match.group(5),
    );
  }

  MarkdownInlineStyle? _parseStyle(String rawStyle) {
    String? color;
    double? size;
    MarkdownFontWeight? weight;
    String? fontFamily;
    String? backgroundColor;
    var propertyCount = 0;

    for (final property in rawStyle.split(',')) {
      final separator = property.indexOf('=');
      if (separator <= 0) return null;
      final name = property.substring(0, separator).trim();
      final value = property.substring(separator + 1).trim();
      if (value.isEmpty) return null;
      propertyCount++;
      switch (name) {
        case 'color':
          color = value;
        case 'size':
          size = double.tryParse(value);
          if (size == null || !size.isFinite || size <= 0) return null;
        case 'weight':
          weight = switch (value) {
            'normal' => MarkdownFontWeight.normal,
            'bold' => MarkdownFontWeight.bold,
            _ => null,
          };
          if (weight == null) return null;
        case 'font':
          fontFamily = value;
        case 'bg':
          backgroundColor = value;
        default:
          return null;
      }
    }
    if (propertyCount == 0) return null;
    return MarkdownInlineStyle(
      color: color,
      size: size,
      weight: weight,
      fontFamily: fontFamily,
      backgroundColor: backgroundColor,
    );
  }

  static String _unescape(String value) {
    final result = StringBuffer();
    for (var index = 0; index < value.length; index++) {
      if (value[index] == r'\' && index + 1 < value.length) index++;
      result.write(value[index]);
    }
    return result.toString();
  }

  int _runLength(int start, String character) {
    var end = start;
    while (end < _source.length && _source[end] == character) {
      end++;
    }
    return end - start;
  }

  String? _charAt(int index) =>
      index >= 0 && index < _source.length ? _source[index] : null;

  static bool _isWordCharacter(String? character) =>
      character != null &&
      RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(character);

  void _appendNode(MarkdownInline node) {
    _flushText();
    _nodes.add(node);
  }

  void _flushText() {
    if (_text.isEmpty) return;
    _nodes.add(MarkdownText(_text.toString()));
    _text.clear();
  }
}

final class _InlineResult {
  const _InlineResult(this.node, this.end);

  final MarkdownInline node;
  final int end;
}

final class _LinkTarget {
  const _LinkTarget(this.destination, this.title);

  final String destination;
  final String? title;
}
