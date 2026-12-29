import 'dart:math' as math;

import 'package:flutter/material.dart';

enum _ViewMode { editor, split, preview }

class MdEditor extends StatefulWidget {
  const MdEditor({super.key});

  @override
  State<MdEditor> createState() => _MdEditorState();
}

class _MdEditorState extends State<MdEditor> {
  bool _sidebarVisible = true;
  _ViewMode _viewMode = _ViewMode.split;
  double _editorFraction = 0.5;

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
              tooltip: _sidebarVisible ? 'Hide sidebar' : 'Show sidebar',
              onPressed: () =>
                  setState(() => _sidebarVisible = !_sidebarVisible),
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
                  for (final mode in _ViewMode.values)
                    _ViewModeButton(
                      mode: mode,
                      selected: _viewMode == mode,
                      compact: compact,
                      onPressed: () => setState(() => _viewMode = mode),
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
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sidebarWidth = math.min(
                  220.0,
                  constraints.maxWidth * 0.32,
                );
                return Row(
                  children: [
                    if (_sidebarVisible) ...[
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
          const _StatusBar(),
        ],
      ),
    );
  }

  Widget _buildWorkspace(ColorScheme colors) {
    const editor = _WorkspacePane(
      title: 'EDITOR',
      icon: Icons.edit_note,
      message: 'Editor placeholder',
      detail: 'Your Markdown editor will appear here.',
    );
    const preview = _WorkspacePane(
      title: 'PREVIEW',
      icon: Icons.visibility_outlined,
      message: 'Preview placeholder',
      detail: 'Your rendered Markdown will appear here.',
    );

    if (_viewMode == _ViewMode.editor) return editor;
    if (_viewMode == _ViewMode.preview) return preview;

    return LayoutBuilder(
      builder: (context, constraints) {
        const dividerWidth = 12.0;
        final available = math.max(0.0, constraints.maxWidth - dividerWidth);
        final minPaneWidth = math.min(180.0, available / 2);
        final editorWidth = (available * _editorFraction).clamp(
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
                  setState(() {
                    final currentWidth = (available * _editorFraction).clamp(
                      minPaneWidth,
                      available - minPaneWidth,
                    );
                    _editorFraction =
                        ((currentWidth + details.delta.dx) / available).clamp(
                          minPaneWidth / available,
                          1 - minPaneWidth / available,
                        );
                  });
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

  final _ViewMode mode;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (mode) {
      _ViewMode.editor => ('Editor', Icons.edit_outlined),
      _ViewMode.split => ('Split', Icons.vertical_split_outlined),
      _ViewMode.preview => ('Preview', Icons.visibility_outlined),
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
    required this.message,
    required this.detail,
  });

  final String title;
  final IconData icon;
  final String message;
  final String detail;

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
          child: Center(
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
  const _StatusBar();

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
              'Lines: --    Words: --    Ln --, Col --',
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
