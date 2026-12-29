final class MdEditorDocument {
  MdEditorDocument({
    this.text = '',
    this.selectionBase = 0,
    this.selectionExtent = 0,
  }) {
    if (selectionBase < -1 || selectionBase > text.length) {
      throw RangeError.range(selectionBase, -1, text.length, 'selectionBase');
    }
    if (selectionExtent < -1 || selectionExtent > text.length) {
      throw RangeError.range(
        selectionExtent,
        -1,
        text.length,
        'selectionExtent',
      );
    }
  }

  static final _lineBreak = RegExp(r'\r\n|\r|\n');
  static final _word = RegExp(r'\S+');

  final String text;
  final int selectionBase;
  final int selectionExtent;

  int get lineCount => _lineBreak.allMatches(text).length + 1;
  int get wordCount => _word.allMatches(text).length;

  int? get cursorLine {
    if (selectionBase < 0 || selectionExtent < 0) return null;
    return _lineBreak.allMatches(text.substring(0, selectionExtent)).length + 1;
  }

  int? get cursorColumn {
    if (selectionBase < 0 || selectionExtent < 0) return null;
    final breaks = _lineBreak.allMatches(text.substring(0, selectionExtent));
    final lineStart = breaks.isEmpty ? 0 : breaks.last.end;
    return selectionExtent - lineStart + 1;
  }
}
