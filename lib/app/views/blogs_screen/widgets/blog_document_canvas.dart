import 'package:flutter/material.dart';
import 'package:moviewebapp/app/models/blog_block.dart';
import 'package:moviewebapp/app/providers/blog_editor_provider.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_image_embed.dart';

const blogBodyStyle = TextStyle(
  fontFamily: 'serif',
  fontSize: 20,
  height: 1.65,
);

class BlogBlockFrame extends StatelessWidget {
  const BlogBlockFrame({
    super.key,
    required this.style,
    required this.child,
    this.number = 1,
  });
  final String style;
  final int number;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: style == 'quote'
        ? const EdgeInsets.only(left: 20)
        : EdgeInsets.zero,
    decoration: style == 'quote'
        ? BoxDecoration(
            border: Border(
              left: BorderSide(
                width: 3,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          )
        : null,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (style == 'bullet' || style == 'number')
          SizedBox(
            width: 32,
            child: Text(
              style == 'bullet' ? '•' : '$number.',
              style: blogBodyStyle,
            ),
          ),
        Expanded(child: child),
      ],
    ),
  );
}

int blogListNumber(List<BlogBlock> blocks, int index) {
  var number = 1;
  for (
    var i = index - 1;
    i >= 0 && blocks[i].style == 'number' && blocks[i].controller != null;
    i--
  ) {
    number++;
  }
  return number;
}

class BlogDocumentCanvas extends StatelessWidget {
  const BlogDocumentCanvas({
    super.key,
    required this.draft,
    required this.onEditImage,
  });
  final BlogEditorProvider draft;
  final void Function(String id, Map<String, dynamic> image) onEditImage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < draft.blocks.length; index++)
        if (draft.blocks[index].controller == null)
          Stack(
            key: ValueKey(draft.blocks[index].id),
            children: [
              GestureDetector(
                onTap: () => onEditImage(
                  draft.blocks[index].id,
                  draft.blocks[index].image!,
                ),
                child: BlogArticleImage(data: draft.blocks[index].image!),
              ),
              Positioned(
                right: 0,
                top: 12,
                child: IconButton.filledTonal(
                  tooltip: 'Remove image',
                  onPressed: () => draft.removeBlock(draft.blocks[index].id),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          )
        else
          _BlogParagraph(
            key: ValueKey(draft.blocks[index].id),
            block: draft.blocks[index],
            draft: draft,
            number: blogListNumber(draft.blocks, index),
          ),
    ],
  );
}

class _BlogParagraph extends StatefulWidget {
  const _BlogParagraph({
    super.key,
    required this.block,
    required this.draft,
    required this.number,
  });
  final BlogBlock block;
  final BlogEditorProvider draft;
  final int number;

  @override
  State<_BlogParagraph> createState() => _BlogParagraphState();
}

class _BlogParagraphState extends State<_BlogParagraph> {
  @override
  void initState() {
    super.initState();
    widget.block.focus.addListener(_focused);
  }

  void _focused() {
    if (!widget.block.focus.hasFocus) return;
    widget.draft.activate(widget.block.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 180),
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  void dispose() {
    widget.block.focus.removeListener(_focused);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlogBlockFrame(
    style: widget.block.style,
    number: widget.number,
    child: TextField(
      controller: widget.block.controller,
      focusNode: widget.block.focus,
      style: blogBodyStyle,
      minLines: 1,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      scrollPadding: const EdgeInsets.only(bottom: 100),
      decoration: const InputDecoration(
        hintText: 'Tell your story…',
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
      onTap: () => widget.draft.activate(widget.block.id),
      onChanged: (_) => widget.draft.splitParagraphs(widget.block.id),
      contextMenuBuilder: (context, editable) =>
          AdaptiveTextSelectionToolbar.buttonItems(
            anchors: editable.contextMenuAnchors,
            buttonItems: [
              ...editable.contextMenuButtonItems,
              for (final entry in {
                'Bold': 'bold',
                'Italic': 'italic',
                'Underline': 'underline',
              }.entries)
                ContextMenuButtonItem(
                  label: entry.key,
                  onPressed: () {
                    widget.draft.activate(widget.block.id);
                    widget.draft.toggle(entry.value);
                    editable.hideToolbar();
                  },
                ),
            ],
          ),
    ),
  );
}
