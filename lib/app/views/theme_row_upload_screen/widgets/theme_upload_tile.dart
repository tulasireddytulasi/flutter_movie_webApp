import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/theme_upload_task.dart';

class ThemeUploadTile extends StatelessWidget {
  const ThemeUploadTile({super.key, required this.task, this.onRemove, this.onRetry, required this.onCopy});

  final ThemeUploadTask task;
  final VoidCallback? onRemove;
  final VoidCallback? onRetry;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: task,
      builder: (context, _) {
        final (statusText, statusColor) = switch (task.status) {
          ThemeUploadStatus.ready => ('Ready', theme.colorScheme.onSurfaceVariant),
          ThemeUploadStatus.invalid => (task.error ?? 'Not supported', theme.colorScheme.error),
          ThemeUploadStatus.uploading => ('Uploading ${(task.progress * 100).round()}%', theme.colorScheme.primary),
          ThemeUploadStatus.saving => ('Saving metadata…', theme.colorScheme.primary),
          ThemeUploadStatus.done => ('Uploaded', Colors.green),
          ThemeUploadStatus.failed => (task.error ?? 'Failed', theme.colorScheme.error),
          ThemeUploadStatus.metadataFailed => (task.error ?? 'Metadata failed', theme.colorScheme.error),
        };
        final showProgress = task.status == ThemeUploadStatus.uploading || task.status == ThemeUploadStatus.saving;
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
                    _Preview(task: task),
                    if (task.status == ThemeUploadStatus.done)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(child: Icon(Icons.check_circle, color: Colors.greenAccent, size: 40)),
                      ),
                    if (task.status == ThemeUploadStatus.ready ||
                        task.status == ThemeUploadStatus.invalid ||
                        task.status == ThemeUploadStatus.failed ||
                        task.status == ThemeUploadStatus.metadataFailed)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton.filledTonal(
                          tooltip: 'Remove',
                          visualDensity: VisualDensity.compact,
                          onPressed: onRemove,
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    if (showProgress)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(
                          value: task.status == ThemeUploadStatus.saving ? null : task.progress,
                          minHeight: 4,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: task.titleController,
                      enabled: task.status == ThemeUploadStatus.ready || task.status == ThemeUploadStatus.failed,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Title',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      ),
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatSize(task.bytes.length)} · $statusText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: statusColor),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: switch (task.status) {
                        ThemeUploadStatus.failed || ThemeUploadStatus.metadataFailed => TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                        ThemeUploadStatus.done when task.url != null => TextButton.icon(
                          onPressed: () => onCopy(task.url!),
                          icon: const Icon(Icons.link, size: 18),
                          label: const Text('Copy URL'),
                        ),
                        _ => const SizedBox(height: 36),
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / 1024).ceil()} KB';
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.task});

  final ThemeUploadTask task;

  @override
  Widget build(BuildContext context) {
    final placeholderColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    if (task.isVideo || task.contentType == null || task.contentType!.contains('heic') || task.contentType!.contains('heif')) {
      return ColoredBox(
        color: placeholderColor,
        child: Icon(task.isVideo ? Icons.play_circle_outline : Icons.insert_drive_file_outlined, size: 44),
      );
    }
    return Image.memory(
      task.bytes,
      fit: BoxFit.cover,
      cacheWidth: 440,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => ColoredBox(color: placeholderColor, child: const Icon(Icons.broken_image_outlined)),
    );
  }
}
