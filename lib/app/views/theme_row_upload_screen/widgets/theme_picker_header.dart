import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/providers/theme_row_upload_controller.dart';
import 'package:provider/provider.dart';

/// Theme dropdown, folder caption and the image pick buttons.
class ThemePickerHeader extends StatelessWidget {
  const ThemePickerHeader({super.key, required this.onError});

  final ValueChanged<String> onError;

  Future<void> _run(BuildContext context, Future<String?> Function() pick) async {
    final error = await pick();
    if (error != null && context.mounted) onError(error);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<ThemeRowUploadController>();
    final selectedTheme = context.select<ThemeRowUploadController, String>((c) => c.theme);
    final picking = context.select<ThemeRowUploadController, bool>((c) => c.picking);
    final uploading = context.select<ThemeRowUploadController, bool>((c) => c.uploading);
    final disabled = picking || uploading;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Theme', style: theme.textTheme.labelLarge),
              DropdownButton<String>(
                value: selectedTheme,
                underline: const SizedBox.shrink(),
                items: [
                  for (final option in ThemeRowUploadController.themes)
                    DropdownMenuItem(value: option, child: Text(option)),
                ],
                onChanged: disabled ? null : (value) => controller.setTheme(value!),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Saving to ${R2Config.postersFolder} · images up to ${R2Config.maxImageBytes ~/ (1024 * 1024)} MB',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: disabled ? null : () => _run(context, controller.pickGallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Add images'),
              ),
              OutlinedButton.icon(
                onPressed: disabled ? null : () => _run(context, controller.pickCameraPhoto),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Photo'),
              ),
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
