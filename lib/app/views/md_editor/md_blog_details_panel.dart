import 'package:flutter/material.dart';

import 'md_blog_details.dart';
import 'md_editor_bloc.dart';

class MdBlogDetailsPanel extends StatelessWidget {
  const MdBlogDetailsPanel({
    super.key,
    required this.details,
    required this.expanded,
    required this.maxHeight,
    required this.onEvent,
  });

  final MdBlogDetails details;
  final bool expanded;
  final double maxHeight;
  final ValueChanged<MdEditorEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          child: InkWell(
            onTap: () => onEvent(const ToggleBlogDetails()),
            child: Semantics(
              expanded: expanded,
              button: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(expanded ? Icons.expand_less : Icons.expand_more),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Blog Details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (expanded)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(
                    'Category',
                    MdBlogDetailsField.category,
                    details.category,
                  ),
                  const SizedBox(height: 12),
                  _field('Title', MdBlogDetailsField.title, details.title),
                  const SizedBox(height: 12),
                  _field(
                    'Cover image URL',
                    MdBlogDetailsField.coverUrl,
                    details.coverUrl,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    'Summary',
                    MdBlogDetailsField.summary,
                    details.summary,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
        Divider(height: 1, color: theme.colorScheme.outlineVariant),
      ],
    );
  }

  Widget _field(
    String label,
    MdBlogDetailsField field,
    String value, {
    TextInputType? keyboardType,
    int maxLines = 1,
  }) => TextFormField(
    key: ValueKey('blog-details-${field.name}'),
    initialValue: value,
    keyboardType: keyboardType,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      isDense: true,
    ),
    onChanged: (value) => onEvent(UpdateBlogDetails(field, value)),
  );
}
