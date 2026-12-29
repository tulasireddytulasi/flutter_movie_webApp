import 'package:flutter/material.dart';

class MdEditorTextPane extends StatefulWidget {
  const MdEditorTextPane({
    super.key,
    required this.controller,
    required this.focusNode,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  State<MdEditorTextPane> createState() => _MdEditorTextPaneState();
}

class _MdEditorTextPaneState extends State<MdEditorTextPane> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scrollController,
    child: TextField(
      key: const ValueKey('markdown-text-input'),
      controller: widget.controller,
      focusNode: widget.focusNode,
      scrollController: _scrollController,
      expands: true,
      minLines: null,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      textAlignVertical: TextAlignVertical.top,
      autocorrect: false,
      enableSuggestions: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 14,
        height: 1.6,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: const InputDecoration(
        hintText: 'Write your Markdown here...',
        labelText: 'Markdown source',
        floatingLabelBehavior: FloatingLabelBehavior.never,
        contentPadding: EdgeInsets.all(16),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    ),
  );
}
