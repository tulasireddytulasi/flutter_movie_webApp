import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/models/theme_row.dart';
import 'package:moviewebapp/app/providers/theme_row_upload_controller.dart';
import 'package:provider/provider.dart';

/// Grid of images already saved in `theme_rows` for the selected theme,
/// each with its title, sort order and an active toggle.
class SavedRowsSection extends StatelessWidget {
  const SavedRowsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.watch<ThemeRowUploadController>();
    final rows = controller.savedRows;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                controller.theme == null ? 'Saved' : 'Saved · theme ${controller.theme}',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              if (rows != null)
                Text('${rows.length} image${rows.length == 1 ? '' : 's'}', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 10),
          if (controller.loadingSaved && rows == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (controller.savedError != null && rows == null)
            Center(
              child: Column(
                children: [
                  Text('Could not load saved images', style: theme.textTheme.bodyMedium),
                  TextButton(onPressed: controller.loadSavedRows, child: const Text('Retry')),
                ],
              ),
            )
          else if (rows == null || rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                controller.theme == null
                    ? 'Enter a theme ID to see its saved images'
                    : 'No images saved for theme ${controller.theme} yet',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          else
            SizedBox(
              height: 300,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: rows.length,
                onReorderItem: (oldIndex, newIndex) async {
                  final error = await controller.reorderSavedRows(oldIndex, newIndex);
                  if (error != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                  }
                },
                itemBuilder: (context, index) => Padding(
                  key: ValueKey(rows[index].id),
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: 200,
                    child: _SavedTile(
                      row: rows[index],
                      onToggle: () async {
                        final error = await controller.toggleRowActive(rows[index]);
                        if (error != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                        }
                      },
                      onCopy: (url) async {
                        await Clipboard.setData(ClipboardData(text: url));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied')));
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedTile extends StatelessWidget {
  const _SavedTile({required this.row, required this.onToggle, required this.onCopy});

  final ThemeRow row;
  final VoidCallback onToggle;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  R2Config.sizedImageUrl(row.imageUrl, width: 440),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
                if (!row.isActive)
                  const ColoredBox(
                    color: Color(0x66000000),
                    child: Center(child: Icon(Icons.visibility_off_outlined, color: Colors.white70, size: 32)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge),
                const SizedBox(height: 2),
                Text('#${row.sortOrder}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Switch(
                      value: row.isActive,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (_) => onToggle(),
                    ),
                    IconButton(
                      tooltip: 'Copy URL',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onCopy(row.imageUrl),
                      icon: const Icon(Icons.link, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
