import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/providers/r2_upload_controller.dart';
import 'package:provider/provider.dart';

/// Folder/limit caption plus the gallery and camera pick buttons.
/// Rebuilds only when picking/uploading flags change via [context.select].
class UploadPickerHeader extends StatelessWidget {
  const UploadPickerHeader({super.key, required this.onError});

  final ValueChanged<String> onError;

  Future<void> _run(BuildContext context, Future<String?> Function() pick) async {
    final error = await pick();
    if (error != null && context.mounted) onError(error);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<R2UploadController>();
    final picking = context.select<R2UploadController, bool>((c) => c.picking);
    final uploading = context.select<R2UploadController, bool>((c) => c.uploading);
    final disabled = picking || uploading;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saving to ${R2Config.folder} · images up to ${R2Config.maxImageBytes ~/ (1024 * 1024)} MB, '
            'videos up to ${R2Config.maxVideoBytes ~/ (1024 * 1024)} MB',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: disabled ? null : () => _run(context, controller.pickGallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
              if (controller.supportsCamera) ...[
                OutlinedButton.icon(
                  onPressed: disabled ? null : () => _run(context, controller.pickCameraPhoto),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Photo'),
                ),
                OutlinedButton.icon(
                  onPressed: disabled ? null : () => _run(context, controller.pickCameraVideo),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Video'),
                ),
              ],
              if (picking)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
