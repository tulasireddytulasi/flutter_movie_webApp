import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'md_editor_bloc.dart';
import 'md_editor_document.dart';
import 'md_editor_text_pane.dart';
import 'md_editor_toolbar.dart';

class MdEditorFrame extends StatelessWidget {
  const MdEditorFrame({
    super.key,
    required this.state,
    required this.onEvent,
    required this.textController,
    required this.editorFocus,
  });

  final MdEditorState state;
  final ValueChanged<MdEditorEvent> onEvent;
  final TextEditingController textController;
  final FocusNode editorFocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canGoBack = ModalRoute.of(context)?.canPop ?? false;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        titleSpacing: 0,
        leadingWidth: canGoBack ? 104 : null,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canGoBack)
              IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
              ),
            IconButton(
              tooltip: state.sidebarVisible ? 'Hide sidebar' : 'Show sidebar',
              onPressed: () => onEvent(const ToggleEditorSidebar()),
              icon: const Icon(Icons.menu),
            ),
          ],
        ),
        title: const Text('Markdown Studio', overflow: TextOverflow.ellipsis),
        actions: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = MediaQuery.sizeOf(context).width < 600;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final mode in MdEditorViewMode.values)
                    _ViewModeButton(
                      mode: mode,
                      selected: state.viewMode == mode,
                      compact: compact,
                      onPressed: () => onEvent(SelectEditorViewMode(mode)),
                    ),
                  const SizedBox(width: 8),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Divider(height: 1, color: colors.outlineVariant),
          MdEditorToolbar(
            enabled: state.viewMode != MdEditorViewMode.preview,
            onFormat: (format) => onEvent(ApplyEditorFormat(format)),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sidebarWidth = math.min(
                  220.0,
                  constraints.maxWidth * 0.32,
                );
                return Row(
                  children: [
                    if (state.sidebarVisible) ...[
                      SizedBox(width: sidebarWidth, child: const _Sidebar()),
                      VerticalDivider(width: 1, color: colors.outlineVariant),
                    ],
                    Expanded(child: _buildWorkspace(colors)),
                  ],
                );
              },
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _StatusBar(document: state.document),
        ],
      ),
    );
  }

  Widget _buildWorkspace(ColorScheme colors) {
    final editor = _WorkspacePane(
      title: 'EDITOR',
      icon: Icons.edit_note,
      content: MdEditorTextPane(
        controller: textController,
        focusNode: editorFocus,
      ),
    );
    const preview = _WorkspacePane(
      title: 'PREVIEW',
      icon: Icons.visibility_outlined,
      message: 'Preview placeholder',
      detail: 'Your rendered Markdown will appear here.',
    );

    if (state.viewMode == MdEditorViewMode.editor) return editor;
    if (state.viewMode == MdEditorViewMode.preview) return preview;

    return LayoutBuilder(
      builder: (context, constraints) {
        const dividerWidth = 12.0;
        final available = math.max(0.0, constraints.maxWidth - dividerWidth);
        final minPaneWidth = math.min(180.0, available / 2);
        final editorWidth = (available * state.editorFraction).clamp(
          minPaneWidth,
          available - minPaneWidth,
        );

        return Row(
          children: [
            SizedBox(width: editorWidth, child: editor),
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                key: const ValueKey('workspace-divider'),
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  if (available == 0) return;
                  onEvent(
                    ResizeEditorSplit(
                      deltaFraction: details.delta.dx / available,
                      minFraction: minPaneWidth / available,
                    ),
                  );
                },
                child: SizedBox(
                  width: dividerWidth,
                  child: Center(
                    child: Container(width: 1, color: colors.outlineVariant),
                  ),
                ),
              ),
            ),
            const Expanded(child: preview),
          ],
        );
      },
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  const _ViewModeButton({
    required this.mode,
    required this.selected,
    required this.compact,
    required this.onPressed,
  });

  final MdEditorViewMode mode;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (mode) {
      MdEditorViewMode.editor => ('Editor', Icons.edit_outlined),
      MdEditorViewMode.split => ('Split', Icons.vertical_split_outlined),
      MdEditorViewMode.preview => ('Preview', Icons.visibility_outlined),
    };
    final colors = Theme.of(context).colorScheme;
    final style = TextButton.styleFrom(
      foregroundColor: selected ? colors.primary : colors.onSurfaceVariant,
      backgroundColor: selected
          ? colors.secondaryContainer
          : Colors.transparent,
    );

    if (compact) {
      return IconButton(
        tooltip: label,
        isSelected: selected,
        onPressed: onPressed,
        icon: Icon(icon),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 12, 12),
            child: Text(
              'EXPLORER',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'File explorer coming soon',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspacePane extends StatelessWidget {
  const _WorkspacePane({
    required this.title,
    required this.icon,
    this.message = '',
    this.detail = '',
    this.content,
  });

  final String title;
  final IconData icon;
  final String message;
  final String detail;
  final Widget? content;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 44,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.outlineVariant)),
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(
          child:
              content ??
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 36, color: colors.outline),
                      const SizedBox(height: 12),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ),
      ],
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.document});

  final MdEditorDocument document;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 32,
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Text(
              'Lines: ${document.lineCount}    Words: ${document.wordCount}    '
              'Ln ${document.cursorLine ?? '--'}, Col ${document.cursorColumn ?? '--'}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
