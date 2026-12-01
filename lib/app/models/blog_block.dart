import 'dart:convert';

import 'package:flutter/material.dart';

class BlogRun {
  BlogRun(this.text, [Map<String, dynamic>? attributes])
    : attributes = Map.from(attributes ?? {});
  final String text;
  final Map<String, dynamic> attributes;
  Map<String, dynamic> toJson() => {'text': text, 'attributes': attributes};
}

TextStyle blogRunStyle(
  Map<String, dynamic> attributes,
  TextStyle base,
) => base.copyWith(
  fontWeight: attributes['bold'] == true ? FontWeight.bold : FontWeight.normal,
  fontStyle: attributes['italic'] == true ? FontStyle.italic : FontStyle.normal,
  fontFamily: attributes['font'] as String? ?? base.fontFamily,
  fontSize: (attributes['size'] as num?)?.toDouble() ?? base.fontSize,
  color: attributes['color'] is int
      ? Color(attributes['color'] as int)
      : attributes['link'] != null
      ? Colors.blue
      : base.color,
  decoration: TextDecoration.combine([
    if (attributes['underline'] == true || attributes['link'] != null)
      TextDecoration.underline,
    if (attributes['strike'] == true) TextDecoration.lineThrough,
  ]),
);

class BlogTextController extends TextEditingController {
  BlogTextController(List<BlogRun> runs)
    : _runs = runs,
      super(text: runs.map((run) => run.text).join());
  List<BlogRun> _runs;
  VoidCallback? onContentChanged;
  Map<String, dynamic>? _typingStyle;
  List<BlogRun> get runs => List.unmodifiable(_runs);

  List<BlogRun> slice(int start, int end) {
    final result = <BlogRun>[];
    var offset = 0;
    for (final run in _runs) {
      final from = (start - offset).clamp(0, run.text.length);
      final to = (end - offset).clamp(0, run.text.length);
      if (to > from) {
        result.add(BlogRun(run.text.substring(from, to), run.attributes));
      }
      offset += run.text.length;
    }
    return result;
  }

  Map<String, dynamic> styleAt(int index) {
    var offset = 0;
    for (final run in _runs) {
      offset += run.text.length;
      if (index < offset) return Map.from(run.attributes);
    }
    return _runs.isEmpty ? {} : Map.from(_runs.last.attributes);
  }

  void _compact(List<BlogRun> runs) {
    _runs = [];
    for (final run in runs.where((run) => run.text.isNotEmpty)) {
      if (_runs.isNotEmpty &&
          jsonEncode(_runs.last.attributes) == jsonEncode(run.attributes)) {
        final last = _runs.removeLast();
        _runs.add(BlogRun(last.text + run.text, last.attributes));
      } else {
        _runs.add(run);
      }
    }
  }

  @override
  set value(TextEditingValue next) {
    final previous = super.value;
    final changed = previous.text != next.text;
    if (changed) {
      var start = 0;
      while (start < previous.text.length &&
          start < next.text.length &&
          previous.text.codeUnitAt(start) == next.text.codeUnitAt(start)) {
        start++;
      }
      var oldEnd = previous.text.length;
      var newEnd = next.text.length;
      while (oldEnd > start &&
          newEnd > start &&
          previous.text.codeUnitAt(oldEnd - 1) ==
              next.text.codeUnitAt(newEnd - 1)) {
        oldEnd--;
        newEnd--;
      }
      final attributes = _typingStyle ?? styleAt(start > 0 ? start - 1 : 0);
      _compact([
        ...slice(0, start),
        BlogRun(next.text.substring(start, newEnd), attributes),
        ...slice(oldEnd, previous.text.length),
      ]);
    } else if (previous.selection != next.selection) {
      _typingStyle = null;
    }
    super.value = next;
    if (changed) onContentChanged?.call();
  }

  void format(String key, dynamic attribute) {
    final range = selection;
    if (!range.isValid) return;
    if (range.isCollapsed) {
      _typingStyle ??= styleAt(range.start > 0 ? range.start - 1 : 0);
      if (attribute == null) {
        _typingStyle!.remove(key);
      } else {
        _typingStyle![key] = attribute;
      }
      notifyListeners();
      return;
    }
    final middle = slice(range.start, range.end).map((run) {
      final attributes = Map<String, dynamic>.from(run.attributes);
      if (attribute == null) {
        attributes.remove(key);
      } else {
        attributes[key] = attribute;
      }
      return BlogRun(run.text, attributes);
    });
    _compact([
      ...slice(0, range.start),
      ...middle,
      ...slice(range.end, text.length),
    ]);
    notifyListeners();
    onContentChanged?.call();
  }

  Map<String, dynamic> get selectedStyle =>
      _typingStyle ?? styleAt(selection.isValid
          ? selection.isCollapsed && selection.start > 0 ? selection.start - 1 : selection.start
          : 0);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final base = style ?? const TextStyle(fontSize: 20, height: 1.65);
    return TextSpan(
      style: base,
      children: [
        for (final run in _runs)
          TextSpan(text: run.text, style: blogRunStyle(run.attributes, base)),
      ],
    );
  }
}

class BlogBlock {
  BlogBlock.text({String? id, List<BlogRun>? runs, this.style = 'paragraph'})
    : id = id ?? _newId(),
      type = 'text',
      image = null,
      controller = BlogTextController(runs ?? []);
  BlogBlock.image(this.image, {String? id})
    : id = id ?? _newId(),
      type = 'image',
      style = 'paragraph',
      controller = null;

  factory BlogBlock.fromJson(Map<String, dynamic> json) {
    if (json['type'] == 'image') {
      return BlogBlock.image(
        Map<String, dynamic>.from(json['image'] as Map),
        id: json['id'] as String?,
      );
    }
    return BlogBlock.text(
      id: json['id'] as String?,
      style: json['style'] as String? ?? 'paragraph',
      runs: (json['runs'] as List)
          .map(
            (run) => BlogRun(
              run['text'] as String,
              Map<String, dynamic>.from(run['attributes'] as Map? ?? {}),
            ),
          )
          .toList(),
    );
  }

  static int _sequence = 0;
  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';
  final String id;
  final String type;
  String style;
  Map<String, dynamic>? image;
  final BlogTextController? controller;
  final focus = FocusNode();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    if (type == 'text') ...{
      'style': style,
      'runs': controller!.runs.map((run) => run.toJson()).toList(),
    },
    if (type == 'image') 'image': image,
  };
  void dispose() {
    controller?.dispose();
    focus.dispose();
  }
}

List<Map<String, dynamic>> normalizeBlogDocument(
  List<Map<String, dynamic>> document,
) {
  if (document.isEmpty || document.first.containsKey('type')) return document;
  final blocks = <Map<String, dynamic>>[];
  var runs = <BlogRun>[];
  void flush(String style) {
    final block = BlogBlock.text(runs: runs, style: style);
    blocks.add(block.toJson());
    block.dispose();
    runs = [];
  }

  for (final operation in document) {
    final insert = operation['insert'];
    final attributes = Map<String, dynamic>.from(
      operation['attributes'] as Map? ?? {},
    );
    if (attributes['size'] is String) {
      attributes['size'] = double.tryParse(attributes['size'] as String);
    }
    if (attributes['color'] is String) {
      attributes['color'] = int.tryParse(
        (attributes['color'] as String).replaceFirst('#', 'ff'),
        radix: 16,
      );
    }
    if (insert is String) {
      final lines = insert.split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].isNotEmpty) runs.add(BlogRun(lines[i], attributes));
        if (i < lines.length - 1) {
          flush(
            attributes['blockquote'] == true
                ? 'quote'
                : attributes['list'] == 'bullet'
                ? 'bullet'
                : attributes['list'] == 'ordered'
                ? 'number'
                : 'paragraph',
          );
        }
      }
    } else if (insert is Map && insert['image'] is String) {
      if (runs.isNotEmpty) flush('paragraph');
      final image = jsonDecode(insert['image'] as String);
      final block = BlogBlock.image(Map<String, dynamic>.from(image as Map));
      blocks.add(block.toJson());
      block.dispose();
    }
  }
  if (runs.isNotEmpty) flush('paragraph');
  return blocks;
}
