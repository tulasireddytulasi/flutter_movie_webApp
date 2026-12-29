import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_bloc.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_document.dart';

void main() {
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
