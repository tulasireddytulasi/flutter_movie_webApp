import 'dart:async';

import 'md_blog_details.dart';
import 'md_editor_document.dart';
import 'md_editor_format.dart';
import 'markdown_ast.dart';
import 'markdown_block_parser.dart';

enum MdEditorViewMode { editor, split, preview }

final class MdEditorState {
  MdEditorState({
    this.sidebarVisible = true,
    this.viewMode = MdEditorViewMode.split,
    this.editorFraction = 0.5,
    this.detailsExpanded = false,
    this.previewThemeInverted = false,
    this.documentGeneration = 0,
    this.blogDetails = const MdBlogDetails(),
    MdEditorDocument? document,
    MarkdownDocument? parsedDocument,
  }) : document = document ?? MdEditorDocument(),
       parsedDocument = parsedDocument ?? MarkdownDocument(blocks: const []);

  final bool sidebarVisible;
  final MdEditorViewMode viewMode;
  final double editorFraction;
  final bool detailsExpanded;
  final bool previewThemeInverted;
  final int documentGeneration;
  final MdBlogDetails blogDetails;
  final MdEditorDocument document;
  final MarkdownDocument parsedDocument;

  MdEditorState copyWith({
    bool? sidebarVisible,
    MdEditorViewMode? viewMode,
    double? editorFraction,
    bool? detailsExpanded,
    bool? previewThemeInverted,
    int? documentGeneration,
    MdBlogDetails? blogDetails,
    MdEditorDocument? document,
    MarkdownDocument? parsedDocument,
  }) => MdEditorState(
    sidebarVisible: sidebarVisible ?? this.sidebarVisible,
    viewMode: viewMode ?? this.viewMode,
    editorFraction: editorFraction ?? this.editorFraction,
    detailsExpanded: detailsExpanded ?? this.detailsExpanded,
    previewThemeInverted: previewThemeInverted ?? this.previewThemeInverted,
    documentGeneration: documentGeneration ?? this.documentGeneration,
    blogDetails: blogDetails ?? this.blogDetails,
    document: document ?? this.document,
    parsedDocument: parsedDocument ?? this.parsedDocument,
  );
}

sealed class MdEditorEvent {
  const MdEditorEvent();
}

final class ToggleEditorSidebar extends MdEditorEvent {
  const ToggleEditorSidebar();
}

final class ToggleBlogDetails extends MdEditorEvent {
  const ToggleBlogDetails();
}

final class ToggleBlogPreviewTheme extends MdEditorEvent {
  const ToggleBlogPreviewTheme();
}

enum MdBlogDetailsField { category, title, coverUrl, summary }

final class UpdateBlogDetails extends MdEditorEvent {
  const UpdateBlogDetails(this.field, this.value);

  final MdBlogDetailsField field;
  final String value;
}

final class SelectEditorViewMode extends MdEditorEvent {
  const SelectEditorViewMode(this.mode);

  final MdEditorViewMode mode;
}

final class UpdateEditorDocument extends MdEditorEvent {
  const UpdateEditorDocument(this.document);

  final MdEditorDocument document;
}

final class OpenEditorDraft extends MdEditorEvent {
  const OpenEditorDraft(this.document, this.details);

  final MdEditorDocument document;
  final MdBlogDetails details;
}

final class ApplyEditorFormat extends MdEditorEvent {
  const ApplyEditorFormat(this.format);

  final MdEditorFormat format;
}

final class ResizeEditorSplit extends MdEditorEvent {
  ResizeEditorSplit({required this.deltaFraction, required this.minFraction}) {
    if (!deltaFraction.isFinite) {
      throw ArgumentError.value(
        deltaFraction,
        'deltaFraction',
        'Must be finite',
      );
    }
    if (!minFraction.isFinite || minFraction < 0 || minFraction > 0.5) {
      throw ArgumentError.value(
        minFraction,
        'minFraction',
        'Must be between 0 and 0.5',
      );
    }
  }

  final double deltaFraction;
  final double minFraction;
}

final class MdEditorBloc {
  MdEditorBloc({MarkdownBlockParser parser = const MarkdownBlockParser()})
    : _parser = parser;

  final MarkdownBlockParser _parser;
  final _states = StreamController<MdEditorState>.broadcast();
  MdEditorState _state = MdEditorState();

  MdEditorState get state => _state;
  Stream<MdEditorState> get stream => _states.stream;

  void add(MdEditorEvent event) {
    if (_states.isClosed) {
      throw StateError('Cannot add events to a closed MdEditorBloc');
    }
    _state = switch (event) {
      ToggleEditorSidebar() => _state.copyWith(
        sidebarVisible: !_state.sidebarVisible,
      ),
      ToggleBlogDetails() => _state.copyWith(
        detailsExpanded: !_state.detailsExpanded,
      ),
      ToggleBlogPreviewTheme() => _state.copyWith(
        previewThemeInverted: !_state.previewThemeInverted,
      ),
      UpdateBlogDetails(:final field, :final value) => _state.copyWith(
        blogDetails: switch (field) {
          MdBlogDetailsField.category => _state.blogDetails.copyWith(
            category: value,
          ),
          MdBlogDetailsField.title => _state.blogDetails.copyWith(title: value),
          MdBlogDetailsField.coverUrl => _state.blogDetails.copyWith(
            coverUrl: value,
          ),
          MdBlogDetailsField.summary => _state.blogDetails.copyWith(
            summary: value,
          ),
        },
      ),
      SelectEditorViewMode(:final mode) => _state.copyWith(viewMode: mode),
      UpdateEditorDocument(:final document) => _withDocument(document),
      OpenEditorDraft(:final document, :final details) =>
        _withDocument(document).copyWith(
          blogDetails: details,
          documentGeneration: _state.documentGeneration + 1,
        ),
      ApplyEditorFormat(:final format) => _withDocument(
        MdEditorFormatter.apply(_state.document, format),
      ),
      ResizeEditorSplit(:final deltaFraction, :final minFraction) =>
        _state.copyWith(
          editorFraction:
              (_state.editorFraction.clamp(minFraction, 1 - minFraction) +
                      deltaFraction)
                  .clamp(minFraction, 1 - minFraction),
        ),
    };
    _states.add(_state);
  }

  MdEditorState _withDocument(MdEditorDocument document) => _state.copyWith(
    document: document,
    parsedDocument: document.text == _state.document.text
        ? _state.parsedDocument
        : _parser.parse(document.text),
  );

  Future<void> close() => _states.close();
}
