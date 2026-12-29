import 'dart:async';

import 'package:flutter/material.dart';

import 'md_editor_bloc.dart';
import 'md_editor_frame.dart';

class MdEditor extends StatefulWidget {
  const MdEditor({super.key});

  @override
  State<MdEditor> createState() => _MdEditorState();
}

class _MdEditorState extends State<MdEditor> {
  final _bloc = MdEditorBloc();

  @override
  void dispose() {
    unawaited(_bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<MdEditorState>(
    stream: _bloc.stream,
    initialData: _bloc.state,
    builder: (context, snapshot) =>
        MdEditorFrame(state: snapshot.requireData, onEvent: _bloc.add),
  );
}
