import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/upload_task.dart';

class UploadTile extends StatelessWidget {
  const UploadTile({super.key, required this.task, this.onRemove, this.onRetry, required this.onCopy});

  final UploadTask task;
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
          UploadTaskStatus.ready => ('Ready', theme.colorScheme.onSurfaceVariant),
          UploadTaskStatus.invalid => (task.error ?? 'Not supported', theme.colorScheme.error),
          UploadTaskStatus.uploading => ('Uploading ${(task.progress * 100).round()}%', theme.colorScheme.primary),
          UploadTaskStatus.done => ('Uploaded', Colors.green),
          UploadTaskStatus.failed => (task.error ?? 'Failed', theme.colorScheme.error),
        };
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
                    _UploadPreview(task: task),
                    if (task.status == UploadTaskStatus.done)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(child: Icon(Icons.check_circle, color: Colors.greenAccent, size: 40)),
                      ),
                    if (task.status != UploadTaskStatus.uploading && task.status != UploadTaskStatus.done)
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
                    if (task.status == UploadTaskStatus.uploading)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(value: task.progress, minHeight: 4),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatSize(task.bytes.length)} · $statusText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: statusColor),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: switch (task.status) {
                        UploadTaskStatus.failed => TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                        UploadTaskStatus.done when task.url != null => TextButton.icon(
                          onPressed: () => onCopy(task.url!),
                          icon: const Icon(Icons.link, size: 18),
                          label: const Text('Copy URL'),
                        ),
                        _ => const SizedBox(height: 40),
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

class _UploadPreview extends StatelessWidget {
  const _UploadPreview({required this.task});

  final UploadTask task;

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
