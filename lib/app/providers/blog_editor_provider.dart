import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:moviewebapp/app/models/blog_block.dart';
import 'package:moviewebapp/app/models/blog_draft.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DraftSaveStatus { loading, saved, saving, unsaved, error }

class BlogEditorProvider extends ChangeNotifier {
  BlogEditorProvider(this.preferences);

  static const draftKey = 'blog_editor_draft_v1';
  static const publishedKey = 'blog_editor_published_v1';
  final SharedPreferences preferences;
  final title = TextEditingController();
  final subtitle = TextEditingController();
  final List<BlogBlock> _blocks = [];
  List<BlogBlock> get blocks => List.unmodifiable(_blocks);
  final List<String> _undo = [];
  final List<String> _redo = [];
  String _current = '[]';
  String? activeBlockId;
  BlogBlock? get activeBlock => _blocks
      .where((block) => block.id == activeBlockId && block.controller != null)
      .firstOrNull;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  DraftSaveStatus status = DraftSaveStatus.loading;
  String? message;
  String? cover;
  String category = 'Movies';
  final List<String> _tags = [];
  List<String> get tags => List.unmodifiable(_tags);
  String _id = DateTime.now().microsecondsSinceEpoch.toString();
  Timer? _debounce;
  bool get canEdit => _ready;
  Future<void> _writes = Future.value();
  bool _disposed = false;
  bool _ready = false;
  int _revision = 0;

  String get bodyText =>
      _blocks.map((block) => block.controller?.text ?? '').join(' ');
  int get wordCount => RegExp(
    r'\S+',
  ).allMatches('${title.text} ${subtitle.text} $bodyText').length;
  int get readMinutes => max(1, (wordCount / 200).ceil());

  void initialize() {
    try {
      final raw = preferences.getString(draftKey);
      if (raw != null) {
        final draft = BlogDraft.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        _blocks.addAll(
          normalizeBlogDocument(draft.document).map(BlogBlock.fromJson),
        );
        _id = draft.id;
        title.text = draft.title;
        subtitle.text = draft.subtitle;
        cover = draft.cover;
        category = draft.category;
        _tags.addAll(draft.tags.take(5));
      }
      if (_blocks.isEmpty || _blocks.last.controller == null) {
        _blocks.add(BlogBlock.text());
      }
      for (final block in _blocks) {
        _attach(block);
      }
      activeBlockId = _blocks
          .firstWhere((block) => block.controller != null)
          .id;
      _current = _encodeDocument();
      status = DraftSaveStatus.saved;
    } catch (_) {
      status = DraftSaveStatus.error;
      message =
          'The saved draft could not be restored. It has not been overwritten.';
      return;
    }
    _ready = true;
    title.addListener(changed);
    subtitle.addListener(changed);
  }

  void _attach(BlogBlock block) {
    block.controller?.onContentChanged = _documentChanged;
  }

  void activate(String id) {
    if (activeBlockId == id) return;
    activeBlockId = id;
    notifyListeners();
  }

  String _encodeDocument() =>
      jsonEncode(_blocks.map((block) => block.toJson()).toList());

  void _documentChanged() {
    if (!_ready || _disposed) return;
    final next = _encodeDocument();
    if (next == _current) return;
    _undo.add(_current);
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
    _current = next;
    changed();
  }

  void _restoreDocument(String encoded) {
    final old = _blocks.toList();
    _blocks
      ..clear()
      ..addAll(
        (jsonDecode(encoded) as List).map(
          (value) =>
              BlogBlock.fromJson(Map<String, dynamic>.from(value as Map)),
        ),
      );
    for (final block in _blocks) {
      _attach(block);
    }
    activeBlockId = _blocks.firstWhere((block) => block.controller != null).id;
    _current = encoded;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final block in old) {
        block.dispose();
      }
    });
    changed();
  }

  void undo() {
    if (!canUndo) return;
    _redo.add(_current);
    _restoreDocument(_undo.removeLast());
  }

  void redo() {
    if (!canRedo) return;
    _undo.add(_current);
    _restoreDocument(_redo.removeLast());
  }

  void format(String key, dynamic value) =>
      activeBlock?.controller?.format(key, value);

  void toggle(String key) {
    final controller = activeBlock?.controller;
    if (controller == null) return;
    controller.format(key, controller.selectedStyle[key] == true ? null : true);
  }

  void setBlockStyle(String style) {
    final block = activeBlock;
    if (block == null) return;
    block.style = block.style == style ? 'paragraph' : style;
    _documentChanged();
  }

  void splitParagraphs(String id) {
    final index = _blocks.indexWhere((block) => block.id == id);
    if (index < 0) return;
    final block = _blocks[index];
    final controller = block.controller!;
    if (!controller.text.contains('\n') ||
        controller.value.composing.isValid &&
            !controller.value.composing.isCollapsed) {
      return;
    }
    final text = controller.text;
    final selection = controller.selection;
    final replacements = <BlogBlock>[];
    var offset = 0;
    BlogBlock? focused;
    var caret = 0;
    for (final line in text.split('\n')) {
      final next = BlogBlock.text(
        runs: controller.slice(offset, offset + line.length),
        style: block.style,
      );
      if (selection.extentOffset >= offset &&
          selection.extentOffset <= offset + line.length) {
        focused = next;
        caret = selection.extentOffset - offset;
      }
      _attach(next);
      replacements.add(next);
      offset += line.length + 1;
    }
    _blocks.replaceRange(index, index + 1, replacements);
    activeBlockId = (focused ?? replacements.last).id;
    final focusTarget = focused ?? replacements.last;
    focusTarget.controller!.selection = TextSelection.collapsed(
      offset: caret.clamp(0, focusTarget.controller!.text.length),
    );
    _documentChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      block.dispose();
      if (!_disposed) focusTarget.focus.requestFocus();
    });
  }

  void insertImage(Map<String, dynamic> image) {
    final active = activeBlock;
    final index = active == null ? _blocks.length - 1 : _blocks.indexOf(active);
    final controller = active?.controller;
    final caret = controller == null
        ? 0
        : controller.selection.isValid
        ? controller.selection.extentOffset
        : controller.text.length;
    final before = BlogBlock.text(
      runs: controller?.slice(0, caret),
      style: active?.style ?? 'paragraph',
    );
    final after = BlogBlock.text(
      runs: controller?.slice(caret, controller.text.length),
    );
    final picture = BlogBlock.image(Map.from(image));
    for (final block in [before, after]) {
      _attach(block);
    }
    _blocks.replaceRange(index, index + 1, [before, picture, after]);
    activeBlockId = after.id;
    after.controller!.selection = const TextSelection.collapsed(offset: 0);
    _documentChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      active?.dispose();
      if (!_disposed) after.focus.requestFocus();
    });
  }

  void updateImage(String id, Map<String, dynamic> image) {
    _blocks.firstWhere((block) => block.id == id).image = Map.from(image);
    _documentChanged();
  }

  void removeBlock(String id) {
    final index = _blocks.indexWhere((block) => block.id == id);
    if (index < 0 || _blocks.length == 1) return;
    final block = _blocks.removeAt(index);
    if (!_blocks.any((block) => block.controller != null)) {
      final empty = BlogBlock.text();
      _attach(empty);
      _blocks.add(empty);
    }
    if (activeBlockId == id) {
      activeBlockId = _blocks
          .firstWhere((block) => block.controller != null)
          .id;
    }
    _documentChanged();
    WidgetsBinding.instance.addPostFrameCallback((_) => block.dispose());
  }

  void changed() {
    if (!_ready || _disposed) return;
    _revision++;
    status = DraftSaveStatus.unsaved;
    message = null;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), save);
    notifyListeners();
  }

  bool addTag(String value) {
    final tag = value.trim().replaceFirst(RegExp(r'^#+'), '');
    if (tag.isEmpty ||
        tag.length > 30 ||
        _tags.length >= 5 ||
        _tags.any((e) => e.toLowerCase() == tag.toLowerCase())) {
      return false;
    }
    _tags.add(tag);
    changed();
    return true;
  }

  void removeTag(String tag) {
    _tags.remove(tag);
    changed();
  }

  void setCategory(String value) {
    category = value;
    changed();
  }

  void setCover(String? value) {
    cover = value;
    changed();
  }

  BlogDraft snapshot({bool published = false}) => BlogDraft(
    id: _id,
    title: title.text.trim(),
    subtitle: subtitle.text.trim(),
    document: _blocks.map((block) => block.toJson()).toList(),
    tags: tags,
    category: category,
    cover: cover,
    updatedAt: DateTime.now(),
    publishedAt: published ? DateTime.now() : null,
  );

  Future<bool> save() async {
    if (!_ready) return false;
    _debounce?.cancel();
    final revision = _revision;
    final encoded = jsonEncode(snapshot().toJson());
    status = DraftSaveStatus.saving;
    if (!_disposed) notifyListeners();
    var succeeded = false;
    final write = _writes.then((_) async {
      try {
        if (utf8.encode(encoded).length > 8 * 1024 * 1024) {
          throw StateError('Draft too large');
        }
        if (!await preferences.setString(draftKey, encoded)) {
          throw StateError('Storage unavailable');
        }
        succeeded = true;
        if (revision == _revision) status = DraftSaveStatus.saved;
      } catch (_) {
        status = DraftSaveStatus.error;
        message =
            'Draft not saved. Local storage may be full. Reduce image sizes and retry.';
      }
      if (!_disposed) notifyListeners();
    });
    _writes = write;
    await write;
    return succeeded;
  }

  Future<bool> publish() async {
    if (title.text.trim().isEmpty || bodyText.trim().isEmpty || tags.isEmpty) {
      message = 'Add a title, some body text, and at least one topic tag.';
      notifyListeners();
      return false;
    }
    if (!await save()) return false;
    try {
      final articles = publishedArticles.toList();
      articles.removeWhere((article) => article.id == _id);
      articles.insert(0, snapshot(published: true));
      final encoded = jsonEncode(
        articles.map((article) => article.toJson()).toList(),
      );
      if (utf8.encode(encoded).length > 16 * 1024 * 1024) {
        throw StateError('Library full');
      }
      if (!await preferences.setString(publishedKey, encoded)) {
        throw StateError('Storage unavailable');
      }
      return true;
    } catch (_) {
      message =
          'Could not publish locally. Your draft is still saved. Check available storage and retry.';
      if (!_disposed) notifyListeners();
      return false;
    }
  }

  List<BlogDraft> get publishedArticles {
    final raw = preferences.getString(publishedKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => BlogDraft.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    title.dispose();
    subtitle.dispose();
    for (final block in _blocks) {
      block.dispose();
    }
    super.dispose();
  }
}
