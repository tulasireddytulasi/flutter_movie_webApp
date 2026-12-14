import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/r2_upload_item.dart';

class UploadTile extends StatelessWidget {
  const UploadTile({super.key, required this.item, this.onRemove, this.onRetry, required this.onCopy});

  final UploadItem item;
  final VoidCallback? onRemove;
  final VoidCallback? onRetry;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: item,
      builder: (context, _) {
        final (statusText, statusColor) = switch (item.status) {
          UploadItemStatus.ready => ('Ready', theme.colorScheme.onSurfaceVariant),
          UploadItemStatus.invalid => (item.error ?? 'Not supported', theme.colorScheme.error),
          UploadItemStatus.uploading => ('Uploading ${(item.progress * 100).round()}%', theme.colorScheme.primary),
          UploadItemStatus.done => ('Uploaded', Colors.green),
          UploadItemStatus.failed => (item.error ?? 'Failed', theme.colorScheme.error),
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
                    _UploadPreview(item: item),
                    if (item.status == UploadItemStatus.done)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(child: Icon(Icons.check_circle, color: Colors.greenAccent, size: 40)),
                      ),
                    if (item.status != UploadItemStatus.uploading && item.status != UploadItemStatus.done)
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
                    if (item.status == UploadItemStatus.uploading)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(value: item.progress, minHeight: 4),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatSize(item.bytes.length)} · $statusText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: statusColor),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: switch (item.status) {
                        UploadItemStatus.failed => TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                        UploadItemStatus.done when item.url != null => TextButton.icon(
                          onPressed: () => onCopy(item.url!),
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
  const _UploadPreview({required this.item});

  final UploadItem item;

  @override
  Widget build(BuildContext context) {
    final placeholderColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    if (item.isVideo || item.contentType == null || item.contentType!.contains('heic') || item.contentType!.contains('heif')) {
      return ColoredBox(
        color: placeholderColor,
        child: Icon(item.isVideo ? Icons.play_circle_outline : Icons.insert_drive_file_outlined, size: 44),
      );
    }
    return Image.memory(
      item.bytes,
      fit: BoxFit.cover,
      cacheWidth: 440,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => ColoredBox(color: placeholderColor, child: const Icon(Icons.broken_image_outlined)),
    );
  }
}
