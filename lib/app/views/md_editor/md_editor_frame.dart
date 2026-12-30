import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'md_blog_details_panel.dart';
import 'md_blog_preview.dart';
import 'md_draft_controller.dart';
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
    this.drafts,
    this.accessMessage,
    this.onSignIn,
    this.onOpenDraft,
    this.onSave,
    this.onRetrySave,
    this.onRefreshDrafts,
    this.onMoreDrafts,
    this.onPublish,
  });

  final MdEditorState state;
  final ValueChanged<MdEditorEvent> onEvent;
  final TextEditingController textController;
  final FocusNode editorFocus;
  final MdDraftState? drafts;
  final String? accessMessage;
  final Future<void> Function()? onSignIn;
  final ValueChanged<String?>? onOpenDraft;
  final VoidCallback? onSave;
  final VoidCallback? onRetrySave;
  final VoidCallback? onRefreshDrafts;
  final VoidCallback? onMoreDrafts;
  final VoidCallback? onPublish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canGoBack = ModalRoute.of(context)?.canPop ?? false;
    final saveAction =
        drafts?.canSave == true &&
            drafts!.dirty &&
            !drafts!.busy &&
            !drafts!.saving
        ? onSave
        : null;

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
                  if (onSave != null)
                    compact
                        ? IconButton(
                            tooltip: 'Save draft',
                            onPressed: saveAction,
                            icon: const Icon(Icons.save_outlined),
                          )
                        : Tooltip(
                            message: 'Save draft',
                            child: TextButton.icon(
                              onPressed: saveAction,
                              icon: const Icon(Icons.save_outlined, size: 18),
                              label: const Text('Save'),
                            ),
                          ),
                  if (onPublish != null)
                    IconButton(
                      tooltip: 'Publish',
                      onPressed:
                          drafts?.canSave == true &&
                              !drafts!.busy &&
                              !drafts!.saving
                          ? onPublish
                          : null,
                      icon: const Icon(Icons.publish),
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
            enabled:
                state.viewMode != MdEditorViewMode.preview &&
                !(drafts?.busy ?? false),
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
                      SizedBox(
                        width: sidebarWidth,
                        child: _Sidebar(
                          drafts: drafts,
                          accessMessage: accessMessage,
                          onSignIn: onSignIn,
                          onOpenDraft: onOpenDraft,
                          onRefresh: onRefreshDrafts,
                          onMore: onMoreDrafts,
                        ),
                      ),
                      VerticalDivider(width: 1, color: colors.outlineVariant),
                    ],
                    Expanded(child: _buildWorkspace(colors)),
                  ],
                );
              },
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _StatusBar(
            document: state.document,
            drafts: drafts,
            accessMessage: accessMessage,
            onRetry: onRetrySave,
          ),
        ],
      ),
    );
  }

  Widget _buildWorkspace(ColorScheme colors) {
    final editor = _WorkspacePane(
      title: 'EDITOR',
      content: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            IgnorePointer(
              ignoring: drafts?.busy ?? false,
              child: MdBlogDetailsPanel(
                key: ValueKey('details-${state.documentGeneration}'),
                details: state.blogDetails,
                expanded: state.detailsExpanded,
                maxHeight: constraints.maxHeight * 0.45,
                onEvent: onEvent,
              ),
            ),
            Expanded(
              child: MdEditorTextPane(
                controller: textController,
                focusNode: editorFocus,
                readOnly: drafts?.busy ?? false,
              ),
            ),
          ],
        ),
      ),
    );
    final preview = _WorkspacePane(
      title: 'PREVIEW',
      content: MdBlogPreview(
        details: state.blogDetails,
        document: state.parsedDocument,
        themeInverted: state.previewThemeInverted,
        onToggleTheme: () => onEvent(const ToggleBlogPreviewTheme()),
      ),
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
            Expanded(child: preview),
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
  const _Sidebar({
    required this.drafts,
    required this.accessMessage,
    required this.onSignIn,
    required this.onOpenDraft,
    required this.onRefresh,
    required this.onMore,
  });

  final MdDraftState? drafts;
  final String? accessMessage;
  final Future<void> Function()? onSignIn;
  final ValueChanged<String?>? onOpenDraft;
  final VoidCallback? onRefresh;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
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
          if (drafts == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('File explorer coming soon'),
            )
          else if (!drafts!.canSave)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(accessMessage ?? 'Sign in to save drafts.'),
                  if (onSignIn != null)
                    TextButton(
                      onPressed: onSignIn,
                      child: const Text('Sign in'),
                    ),
                ],
              ),
            )
          else ...[
            Wrap(
              children: [
                TextButton(
                  onPressed: drafts!.busy || drafts!.saving
                      ? null
                      : () => onOpenDraft?.call(null),
                  child: const Text('New draft'),
                ),
                IconButton(
                  tooltip: 'Refresh drafts',
                  onPressed: drafts!.loadingList ? null : onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final draft in drafts!.drafts)
                    ListTile(
                      dense: true,
                      selected: draft.id == drafts!.draftId,
                      title: Text(
                        draft.title.trim().isEmpty
                            ? 'Untitled draft'
                            : draft.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: drafts!.busy || drafts!.saving
                          ? null
                          : () => onOpenDraft?.call(draft.id),
                    ),
                  if (drafts!.loadingList)
                    const Center(child: CircularProgressIndicator())
                  else if (drafts!.drafts.isEmpty && !drafts!.hasMore)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No drafts yet'),
                    ),
                  if (drafts!.hasMore)
                    TextButton(
                      onPressed: onMore,
                      child: const Text('Load more'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WorkspacePane extends StatelessWidget {
  const _WorkspacePane({required this.title, required this.content});

  final String title;
  final Widget content;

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
        Expanded(child: content),
      ],
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.document,
    required this.drafts,
    required this.accessMessage,
    required this.onRetry,
  });

  final MdEditorDocument document;
  final MdDraftState? drafts;
  final String? accessMessage;
  final VoidCallback? onRetry;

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
            if (drafts != null) ...[
              const SizedBox(width: 20),
              Text(
                (drafts!.error == 'Sign in to save this draft.'
                        ? accessMessage
                        : drafts!.error) ??
                    (!drafts!.canSave
                        ? (accessMessage ?? 'Sign in to save')
                        : drafts!.publishing
                        ? 'Publishing...'
                        : drafts!.publicationMessage != null
                        ? drafts!.publicationMessage!
                        : drafts!.saving
                        ? 'Saving...'
                        : drafts!.dirty
                        ? 'Unsaved changes'
                        : drafts!.draftId == null
                        ? 'New draft'
                        : 'Saved'),
                style: theme.textTheme.labelSmall,
              ),
              if (drafts!.saveError && drafts!.dirty)
                TextButton(
                  onPressed: drafts!.busy || drafts!.saving ? null : onRetry,
                  child: const Text('Retry save'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
