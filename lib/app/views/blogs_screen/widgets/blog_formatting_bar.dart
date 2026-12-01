import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/blog_editor_provider.dart';

class BlogFormattingBar extends StatelessWidget {
  const BlogFormattingBar({
    super.key,
    required this.draft,
    required this.onImage,
    required this.onLink,
  });
  final BlogEditorProvider draft;
  final VoidCallback onImage;
  final VoidCallback onLink;

  void _focus() => draft.activeBlock?.focus.requestFocus();

  @override
  Widget build(BuildContext context) {
    final controller = draft.activeBlock?.controller;
    if (controller == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final selected = controller.selectedStyle;
        return Material(
          elevation: 8,
          child: SizedBox(
            height: 56,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Insert image at cursor',
                    onPressed: onImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                  ),
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: draft.canUndo ? draft.undo : null,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    onPressed: draft.canRedo ? draft.redo : null,
                    icon: const Icon(Icons.redo),
                  ),
                  const VerticalDivider(indent: 12, endIndent: 12),
                  for (final entry in {
                    'bold': (Icons.format_bold, 'Bold'),
                    'italic': (Icons.format_italic, 'Italic'),
                    'underline': (Icons.format_underlined, 'Underline'),
                    'strike': (Icons.strikethrough_s, 'Strikethrough'),
                  }.entries)
                    IconButton(
                      tooltip: entry.value.$2,
                      isSelected: selected[entry.key] == true,
                      onPressed: () {
                        draft.toggle(entry.key);
                        _focus();
                      },
                      icon: Icon(entry.value.$1),
                    ),
                  PopupMenuButton<String>(
                    tooltip: 'Font family',
                    icon: const Icon(Icons.font_download_outlined),
                    onSelected: (value) {
                      draft.format('font', value);
                      _focus();
                    },
                    itemBuilder: (_) =>
                        [
                              'serif',
                              'sans-serif',
                              'monospace',
                              'MontserratRegular',
                            ]
                            .map(
                              (font) => CheckedPopupMenuItem(
                                value: font,
                                checked: selected['font'] == font,
                                child: Text(
                                  font,
                                  style: TextStyle(fontFamily: font),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                  PopupMenuButton<double>(
                    tooltip: 'Font size',
                    icon: const Icon(Icons.format_size),
                    onSelected: (value) {
                      draft.format('size', value);
                      _focus();
                    },
                    itemBuilder: (_) =>
                        [14.0, 16.0, 18.0, 20.0, 24.0, 32.0, 40.0]
                            .map(
                              (size) => CheckedPopupMenuItem(
                                value: size,
                                checked: selected['size'] == size,
                                child: Text('${size.toInt()} px'),
                              ),
                            )
                            .toList(),
                  ),
                  PopupMenuButton<int>(
                    tooltip: 'Text color',
                    icon: const Icon(Icons.format_color_text),
                    onSelected: (value) {
                      draft.format('color', value == 0 ? null : value);
                      _focus();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 0, child: Text('Automatic')),
                      for (final entry in {
                        'Ink': 0xFF242424,
                        'White': 0xFFF5F5F5,
                        'Red': 0xFFCF3838,
                        'Blue': 0xFF2678CE,
                        'Green': 0xFF298550,
                        'Amber': 0xFFAF7700,
                      }.entries)
                        PopupMenuItem(
                          value: entry.value,
                          child: Row(
                            children: [
                              Icon(
                                Icons.circle,
                                color: Color(entry.value),
                                size: 18,
                              ),
                              const SizedBox(width: 12),
                              Text(entry.key),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const VerticalDivider(indent: 12, endIndent: 12),
                  for (final entry in {
                    'quote': (Icons.format_quote, 'Blockquote'),
                    'bullet': (Icons.format_list_bulleted, 'Bulleted list'),
                    'number': (Icons.format_list_numbered, 'Numbered list'),
                  }.entries)
                    IconButton(
                      tooltip: entry.value.$2,
                      isSelected: draft.activeBlock?.style == entry.key,
                      onPressed: () {
                        draft.setBlockStyle(entry.key);
                        _focus();
                      },
                      icon: Icon(entry.value.$1),
                    ),
                  IconButton(
                    tooltip: 'Insert link',
                    onPressed: onLink,
                    icon: const Icon(Icons.link),
                  ),
                  IconButton(
                    tooltip: 'Remove link',
                    onPressed: () {
                      draft.format('link', null);
                      _focus();
                    },
                    icon: const Icon(Icons.link_off),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
