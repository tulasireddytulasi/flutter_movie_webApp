import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_bloc.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_document.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_format.dart';
import 'package:moviewebapp/app/views/md_editor/markdown_ast.dart';

void main() {
  test('blog details events preserve other fields and editor state', () async {
    final bloc = MdEditorBloc();
    bloc.add(
      UpdateEditorDocument(
        MdEditorDocument(text: 'body', selectionBase: 4, selectionExtent: 4),
      ),
    );
    final parsed = bloc.state.parsedDocument;
    bloc.add(const ToggleBlogDetails());
    bloc.add(const UpdateBlogDetails(MdBlogDetailsField.category, 'Movies'));
    bloc.add(const UpdateBlogDetails(MdBlogDetailsField.title, 'Doomsday'));
    bloc.add(
      const UpdateBlogDetails(
        MdBlogDetailsField.coverUrl,
        'https://example.com/image.jpg',
      ),
    );
    bloc.add(const UpdateBlogDetails(MdBlogDetailsField.summary, 'A summary'));
    bloc.add(const ToggleBlogDetails());
    bloc.add(const SelectEditorViewMode(MdEditorViewMode.preview));

    expect(bloc.state.detailsExpanded, isFalse);
    expect(bloc.state.blogDetails.category, 'Movies');
    expect(bloc.state.blogDetails.title, 'Doomsday');
    expect(bloc.state.blogDetails.coverUrl, 'https://example.com/image.jpg');
    expect(bloc.state.blogDetails.summary, 'A summary');
    expect(bloc.state.document.text, 'body');
    expect(bloc.state.parsedDocument, same(parsed));
    await bloc.close();
  });

  test(
    'format events wrap forward and reversed selections without losing frame state',
    () async {
      final bloc = MdEditorBloc();
      bloc.add(const ToggleEditorSidebar());
      for (final (format, expected, offset) in [
        (MdEditorFormat.bold, 'a **hello** z', 4),
        (MdEditorFormat.italic, 'a *hello* z', 3),
        (MdEditorFormat.inlineCode, 'a `hello` z', 3),
      ]) {
        bloc.add(
          UpdateEditorDocument(
            MdEditorDocument(
              text: 'a hello z',
              selectionBase: 7,
              selectionExtent: 2,
            ),
          ),
        );
        bloc.add(ApplyEditorFormat(format));
        expect(bloc.state.document.text, expected);
        expect(bloc.state.document.selectionBase, offset);
        expect(bloc.state.document.selectionExtent, offset + 5);
        expect(bloc.state.sidebarVisible, isFalse);
      }
      await bloc.close();
    },
  );

  test('empty selection inserts a selected template at the caret', () {
    for (final (format, expected, selected) in [
      (MdEditorFormat.bold, 'a **bold text**b', 'bold text'),
      (MdEditorFormat.italic, 'a *italic text*b', 'italic text'),
      (MdEditorFormat.inlineCode, 'a `code`b', 'code'),
      (MdEditorFormat.link, 'a [link text](https://example.com)b', 'link text'),
      (
        MdEditorFormat.image,
        'a ![alt text](https://example.com/image.png)b',
        'alt text',
      ),
    ]) {
      final result = MdEditorFormatter.apply(
        MdEditorDocument(text: 'a b', selectionBase: 2, selectionExtent: 2),
        format,
      );
      expect(result.text, expected);
      expect(
        result.text.substring(result.selectionBase, result.selectionExtent),
        selected,
      );
    }
    final noSelection = MdEditorFormatter.apply(
      MdEditorDocument(text: 'end', selectionBase: -1, selectionExtent: -1),
      MdEditorFormat.bold,
    );
    expect(noSelection.text, 'end**bold text**');
  });

  test(
    'link and image preserve selected labels and select their destinations',
    () {
      for (final (format, expected, destination) in [
        (
          MdEditorFormat.link,
          '[label](https://example.com)',
          'https://example.com',
        ),
        (
          MdEditorFormat.image,
          '![label](https://example.com/image.png)',
          'https://example.com/image.png',
        ),
      ]) {
        final result = MdEditorFormatter.apply(
          MdEditorDocument(text: 'label', selectionBase: 0, selectionExtent: 5),
          format,
        );
        expect(result.text, expected);
        expect(
          result.text.substring(result.selectionBase, result.selectionExtent),
          destination,
        );
      }
    },
  );

  test(
    'headings prefix selected lines, replace existing markers and map the caret',
    () {
      final result = MdEditorFormatter.apply(
        MdEditorDocument(
          text: 'before\none\n## two\nafter',
          selectionBase: 17,
          selectionExtent: 7,
        ),
        MdEditorFormat.heading3,
      );
      expect(result.text, 'before\n###one\n###two\nafter');
      expect(result.selectionBase, 20);
      expect(result.selectionExtent, 10);
      final caret = MdEditorFormatter.apply(
        MdEditorDocument(text: 'hello', selectionBase: 2, selectionExtent: 2),
        MdEditorFormat.heading2,
      );
      expect(caret.text, '##hello');
      expect(caret.selectionBase, 4);
      expect(caret.selectionExtent, 4);
      final template = MdEditorFormatter.apply(
        MdEditorDocument(),
        MdEditorFormat.heading1,
      );
      expect(template.text, '#Heading');
      expect(
        template.text.substring(
          template.selectionBase,
          template.selectionExtent,
        ),
        'Heading',
      );
    },
  );

  test(
    'inline code chooses delimiters that do not collide with the selected code',
    () {
      final result = MdEditorFormatter.apply(
        MdEditorDocument(text: '`x``', selectionBase: 0, selectionExtent: 4),
        MdEditorFormat.inlineCode,
      );
      expect(result.text, '``` `x`` ```');
      expect(
        result.text.substring(result.selectionBase, result.selectionExtent),
        '`x``',
      );
    },
  );

  test(
    'document updates preserve frame state and selection-only changes',
    () async {
      final bloc = MdEditorBloc();
      bloc.add(const ToggleEditorSidebar());
      bloc.add(
        UpdateEditorDocument(
          MdEditorDocument(
            text: 'one\n\n two\tthree\n',
            selectionBase: 0,
            selectionExtent: 7,
          ),
        ),
      );
      expect(bloc.state.document.lineCount, 4);
      expect(bloc.state.document.wordCount, 3);
      expect(bloc.state.document.cursorLine, 3);
      expect(bloc.state.document.cursorColumn, 3);
      final previous = bloc.state.document;
      final parsedDocument = bloc.state.parsedDocument;
      bloc.add(
        UpdateEditorDocument(
          MdEditorDocument(
            text: previous.text,
            selectionBase: 3,
            selectionExtent: 3,
          ),
        ),
      );
      expect(bloc.state.sidebarVisible, isFalse);
      expect(bloc.state.document.cursorLine, 1);
      expect(bloc.state.document.cursorColumn, 4);
      expect(previous.selectionExtent, 7);
      expect(bloc.state.parsedDocument, same(parsedDocument));
      bloc.add(
        UpdateEditorDocument(
          MdEditorDocument(
            text: 'changed',
            selectionBase: 7,
            selectionExtent: 7,
          ),
        ),
      );
      expect(bloc.state.parsedDocument, isNot(same(parsedDocument)));
      expect(
        ((bloc.state.parsedDocument.blocks.single as MarkdownParagraph)
                    .children
                    .single
                as MarkdownText)
            .value,
        'changed',
      );
      await bloc.close();
    },
  );

  test(
    'document metrics handle empty text, CRLF and unavailable selection',
    () {
      final empty = MdEditorDocument();
      expect(empty.lineCount, 1);
      expect(empty.wordCount, 0);
      expect(empty.cursorLine, 1);
      expect(empty.cursorColumn, 1);
      final multiline = MdEditorDocument(
        text: 'a\r\nb\r\n',
        selectionBase: 6,
        selectionExtent: 6,
      );
      expect(multiline.lineCount, 3);
      expect(multiline.wordCount, 2);
      expect(multiline.cursorLine, 3);
      expect(multiline.cursorColumn, 1);
      final unselected = MdEditorDocument(
        selectionBase: -1,
        selectionExtent: -1,
      );
      expect(unselected.cursorLine, isNull);
      expect(unselected.cursorColumn, isNull);
    },
  );

  test(
    'events emit immutable state without resetting other frame settings',
    () async {
      final bloc = MdEditorBloc();
      final initialState = bloc.state;
      final states = <MdEditorState>[];
      final subscription = bloc.stream.listen(states.add);

      bloc.add(const ToggleEditorSidebar());
      bloc.add(const SelectEditorViewMode(MdEditorViewMode.preview));
      await Future<void>.delayed(Duration.zero);

      expect(states.map((state) => state.sidebarVisible), [false, false]);
      expect(states.last.viewMode, MdEditorViewMode.preview);
      expect(initialState.sidebarVisible, isTrue);
      expect(initialState.viewMode, MdEditorViewMode.split);

      await subscription.cancel();
      await bloc.close();
    },
  );

  test(
    'rapid resize events accumulate and reverse at the pane limit',
    () async {
      final bloc = MdEditorBloc();
      bloc.add(ResizeEditorSplit(deltaFraction: 0.1, minFraction: 0.2));
      bloc.add(ResizeEditorSplit(deltaFraction: 0.1, minFraction: 0.2));
      expect(bloc.state.editorFraction, closeTo(0.7, 0.0001));

      bloc.add(ResizeEditorSplit(deltaFraction: 2, minFraction: 0.2));
      expect(bloc.state.editorFraction, 0.8);
      bloc.add(ResizeEditorSplit(deltaFraction: -0.1, minFraction: 0.2));
      expect(bloc.state.editorFraction, closeTo(0.7, 0.0001));
      bloc.add(ResizeEditorSplit(deltaFraction: -2, minFraction: 0.2));
      expect(bloc.state.editorFraction, 0.2);
      await bloc.close();
    },
  );

  test(
    'resize uses current layout limits after narrowing the workspace',
    () async {
      final bloc = MdEditorBloc();
      bloc.add(ResizeEditorSplit(deltaFraction: 0.4, minFraction: 0.1));
      bloc.add(ResizeEditorSplit(deltaFraction: -0.05, minFraction: 0.3));
      expect(bloc.state.editorFraction, closeTo(0.65, 0.0001));
      await bloc.close();
    },
  );
}
