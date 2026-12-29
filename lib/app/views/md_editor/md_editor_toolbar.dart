import 'package:flutter/material.dart';

import 'md_editor_format.dart';

class MdEditorToolbar extends StatelessWidget {
  const MdEditorToolbar({
    super.key,
    required this.enabled,
    required this.onFormat,
  });

  final bool enabled;
  final ValueChanged<MdEditorFormat> onFormat;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          _button('Bold', Icons.format_bold, MdEditorFormat.bold),
          _button('Italic', Icons.format_italic, MdEditorFormat.italic),
          _button('Inline code', Icons.code, MdEditorFormat.inlineCode),
          const SizedBox(height: 24, child: VerticalDivider()),
          PopupMenuButton<MdEditorFormat>(
            tooltip: 'Headings',
            enabled: enabled,
            onSelected: onFormat,
            icon: const Icon(Icons.title),
            itemBuilder: (context) => [
              for (final (level, format) in [
                (1, MdEditorFormat.heading1),
                (2, MdEditorFormat.heading2),
                (3, MdEditorFormat.heading3),
                (4, MdEditorFormat.heading4),
                (5, MdEditorFormat.heading5),
                (6, MdEditorFormat.heading6),
              ])
                PopupMenuItem(value: format, child: Text('Heading $level')),
            ],
          ),
          const SizedBox(height: 24, child: VerticalDivider()),
          _button('Link', Icons.link, MdEditorFormat.link),
          _button('Image', Icons.image_outlined, MdEditorFormat.image),
        ],
      ),
    ),
  );

  Widget _button(String tooltip, IconData icon, MdEditorFormat format) =>
      IconButton(
        tooltip: tooltip,
        onPressed: enabled ? () => onFormat(format) : null,
        icon: Icon(icon, size: 20),
      );
}
