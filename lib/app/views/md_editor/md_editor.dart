import 'dart:async';

import 'package:flutter/material.dart';

import 'md_editor_bloc.dart';
import 'md_editor_document.dart';
import 'md_editor_frame.dart';

class MdEditor extends StatefulWidget {
  const MdEditor({super.key});

  @override
  State<MdEditor> createState() => _MdEditorState();
}

class _MdEditorState extends State<MdEditor> {
  final _bloc = MdEditorBloc();
  late final TextEditingController _textController;
  final _editorFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final document = _bloc.state.document;
    _textController = TextEditingController.fromValue(
      TextEditingValue(
        text: document.text,
        selection: TextSelection(
          baseOffset: document.selectionBase,
          extentOffset: document.selectionExtent,
        ),
      ),
    )..addListener(_onEditingChanged);
  }

  void _onEditingChanged() {
    final value = _textController.value;
    final document = _bloc.state.document;
    if (value.text == document.text &&
        value.selection.baseOffset == document.selectionBase &&
        value.selection.extentOffset == document.selectionExtent) {
      return;
    }
    _bloc.add(
      UpdateEditorDocument(
        MdEditorDocument(
          text: value.text,
          selectionBase: value.selection.baseOffset,
          selectionExtent: value.selection.extentOffset,
        ),
      ),
    );
  }

  void _onEvent(MdEditorEvent event) {
    _bloc.add(event);
    if (event is ApplyEditorFormat) {
      final document = _bloc.state.document;
      _textController.value = TextEditingValue(
        text: document.text,
        selection: TextSelection(
          baseOffset: document.selectionBase,
          extentOffset: document.selectionExtent,
        ),
      );
      _editorFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onEditingChanged);
    _textController.dispose();
    _editorFocus.dispose();
    unawaited(_bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<MdEditorState>(
    stream: _bloc.stream,
    initialData: _bloc.state,
    builder: (context, snapshot) => MdEditorFrame(
      state: snapshot.requireData,
      onEvent: _onEvent,
      textController: _textController,
      editorFocus: _editorFocus,
    ),
  );
}
