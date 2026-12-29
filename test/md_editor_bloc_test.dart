import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor_bloc.dart';

void main() {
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
