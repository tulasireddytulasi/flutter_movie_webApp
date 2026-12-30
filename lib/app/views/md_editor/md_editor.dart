import 'dart:async';

import 'package:flutter/material.dart';

import 'md_editor_bloc.dart';
import 'md_editor_document.dart';
import 'md_editor_frame.dart';
import 'md_draft_controller.dart';
import 'md_draft_repository.dart';
import 'md_publish_repository.dart';

enum _UnsavedChoice { save, discard, cancel }

class MdEditor extends StatefulWidget {
  const MdEditor({
    super.key,
    this.draftRepository,
    this.publisher,
    this.userId,
    this.canSaveDrafts = true,
    this.accessMessage,
    this.onSignIn,
  });

  final MdDraftRepository? draftRepository;
  final MdPublishRepository? publisher;
  final String? userId;
  final bool canSaveDrafts;
  final String? accessMessage;
  final Future<void> Function()? onSignIn;

  @override
  State<MdEditor> createState() => _MdEditorState();
}

class _MdEditorState extends State<MdEditor> {
  final _bloc = MdEditorBloc();
  late final TextEditingController _textController;
  final _editorFocus = FocusNode();
  MdDraftController? _drafts;
  final _allowPop = ValueNotifier(false);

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
    final repository = widget.draftRepository;
    if (repository != null) {
      _drafts = MdDraftController(
        repository: repository,
        publisher: widget.publisher,
        userId: widget.userId,
        canSave: widget.canSaveDrafts,
        onOpen: _openDraft,
      );
    }
  }

  @override
  void didUpdateWidget(covariant MdEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userId != oldWidget.userId ||
        widget.canSaveDrafts != oldWidget.canSaveDrafts) {
      _drafts?.setUser(widget.userId, canSave: widget.canSaveDrafts);
    }
  }

  void _openDraft(MdDraft draft) {
    final document = MdEditorDocument(text: draft.markdown);
    _bloc.add(OpenEditorDraft(document, draft.details));
    _textController.value = TextEditingValue(
      text: document.text,
      selection: const TextSelection.collapsed(offset: 0),
    );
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
    _drafts?.update(_bloc.state.document.text, _bloc.state.blogDetails);
  }

  void _onEvent(MdEditorEvent event) {
    _bloc.add(event);
    _drafts?.update(_bloc.state.document.text, _bloc.state.blogDetails);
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

  Future<_UnsavedChoice> _chooseUnsavedChanges() async {
    final choice = await showDialog<_UnsavedChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsaved changes'),
        content: const Text('Save your changes before continuing?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _UnsavedChoice.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _UnsavedChoice.discard),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _UnsavedChoice.save),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    return choice ?? _UnsavedChoice.cancel;
  }

  Future<void> _leaveEditor() async {
    final drafts = _drafts;
    if (drafts == null || !drafts.beginExit()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      var discard = false;
      if (drafts.state.dirty) {
        final choice = await _chooseUnsavedChanges();
        if (!mounted || choice == _UnsavedChoice.cancel) return;
        if (choice == _UnsavedChoice.save && !await drafts.flush()) return;
        discard = choice == _UnsavedChoice.discard;
      }
      if (!mounted) return;
      _allowPop.value = true;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (drafts.state.dirty && !discard) {
        _allowPop.value = false;
        return;
      }
      Navigator.of(context).pop();
    } finally {
      if (mounted) drafts.endExit();
    }
  }

  Future<void> _openSelectedDraft(String? id) async {
    final drafts = _drafts;
    if (drafts == null || !drafts.beginExit()) return;
    _editorFocus.unfocus();
    var discard = false;
    try {
      if (drafts.state.dirty) {
        final choice = await _chooseUnsavedChanges();
        if (!mounted || choice == _UnsavedChoice.cancel) return;
        if (choice == _UnsavedChoice.save && !await drafts.flush()) return;
        discard = choice == _UnsavedChoice.discard;
      }
    } finally {
      drafts.endExit();
    }
    if (mounted) await drafts.open(id, discardChanges: discard);
  }

  Future<void> _confirmPublish() async {
    final drafts = _drafts;
    if (drafts == null || drafts.state.busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish blog?'),
        content: const Text(
          'Publishing saves the draft and makes this version public. Older versions and files '
          'created during a failed publish may remain publicly accessible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await drafts.publish();
  }

  @override
  void dispose() {
    _textController.removeListener(_onEditingChanged);
    _textController.dispose();
    _editorFocus.dispose();
    _allowPop.dispose();
    final drafts = _drafts;
    if (drafts != null) unawaited(drafts.close());
    unawaited(_bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<MdEditorState>(
    stream: _bloc.stream,
    initialData: _bloc.state,
    builder: (context, snapshot) {
      final drafts = _drafts;
      if (drafts == null) {
        return MdEditorFrame(
          state: snapshot.requireData,
          onEvent: _onEvent,
          textController: _textController,
          editorFocus: _editorFocus,
        );
      }
      return StreamBuilder<MdDraftState>(
        stream: drafts.stream,
        initialData: drafts.state,
        builder: (context, draftSnapshot) {
          final draftState = draftSnapshot.requireData;
          return ValueListenableBuilder<bool>(
            valueListenable: _allowPop,
            builder: (context, allowPop, child) => PopScope(
              canPop: allowPop,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && !draftState.busy && !draftState.saving) {
                  unawaited(_leaveEditor());
                }
              },
              child: MdEditorFrame(
                state: snapshot.requireData,
                onEvent: _onEvent,
                textController: _textController,
                editorFocus: _editorFocus,
                drafts: draftState,
                accessMessage: widget.accessMessage,
                onSignIn: widget.onSignIn,
                onOpenDraft: (id) => unawaited(_openSelectedDraft(id)),
                onSave: () => unawaited(drafts.flush()),
                onRetrySave: () => unawaited(drafts.flush()),
                onRefreshDrafts: () => unawaited(drafts.refresh()),
                onMoreDrafts: () => unawaited(drafts.loadMore()),
                onPublish: widget.publisher == null
                    ? null
                    : () => unawaited(_confirmPublish()),
              ),
            ),
          );
        },
      );
    },
  );
}
