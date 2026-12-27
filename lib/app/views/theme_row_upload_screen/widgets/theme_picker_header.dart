import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/providers/theme_row_upload_controller.dart';
import 'package:provider/provider.dart';

/// Theme id field, folder caption and the image pick buttons.
class ThemePickerHeader extends StatefulWidget {
  const ThemePickerHeader({super.key, required this.onError});

  final ValueChanged<String> onError;

  @override
  State<ThemePickerHeader> createState() => _ThemePickerHeaderState();
}

class _ThemePickerHeaderState extends State<ThemePickerHeader> {
  late final TextEditingController _themeField;

  @override
  void initState() {
    super.initState();
    _themeField = TextEditingController(text: context.read<ThemeRowUploadController>().themeInput);
  }

  @override
  void dispose() {
    _themeField.dispose();
    super.dispose();
  }

  Future<void> _run(BuildContext context, Future<String?> Function() pick) async {
    final error = await pick();
    if (error != null && context.mounted) widget.onError(error);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<ThemeRowUploadController>();
    final themeInput = context.select<ThemeRowUploadController, String>((c) => c.themeInput);
    final themeValid = context.select<ThemeRowUploadController, bool>((c) => c.theme != null);
    final picking = context.select<ThemeRowUploadController, bool>((c) => c.picking);
    final uploading = context.select<ThemeRowUploadController, bool>((c) => c.uploading);
    final disabled = picking || uploading;
    if (_themeField.text != themeInput) _themeField.text = themeInput;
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
              SizedBox(
                width: 140,
                child: TextField(
                  controller: _themeField,
                  enabled: !disabled,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'ID (e.g. 666)',
                    errorText: themeValid || themeInput.isEmpty ? null : 'Numbers only',
                  ),
                  onChanged: controller.setThemeInput,
                ),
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
