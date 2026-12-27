import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/theme_row_upload_controller.dart';
import 'package:provider/provider.dart';

/// Bottom "Upload & save" action, hidden when the queue is empty.
class ThemeSubmitBar extends StatelessWidget {
  const ThemeSubmitBar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeRowUploadController>();
    if (controller.tasks.isEmpty) return const SizedBox.shrink();
    final pending = controller.pendingCount;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: controller.uploading || pending == 0 || controller.theme == null ? null : controller.uploadAll,
          icon: controller.uploading
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.cloud_upload_outlined),
          label: Text(controller.uploading ? 'Uploading…' : 'Upload & save ($pending)'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
      ),
    );
  }
}
