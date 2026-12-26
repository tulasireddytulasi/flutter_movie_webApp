import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/core/responses/r2_upload_service.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/providers/theme_row_upload_controller.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_empty_state.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_login_prompt.dart';
import 'package:moviewebapp/app/views/theme_row_upload_screen/widgets/saved_rows_section.dart';
import 'package:moviewebapp/app/views/theme_row_upload_screen/widgets/theme_picker_header.dart';
import 'package:moviewebapp/app/views/theme_row_upload_screen/widgets/theme_submit_bar.dart';
import 'package:moviewebapp/app/views/theme_row_upload_screen/widgets/theme_upload_tile.dart';
import 'package:provider/provider.dart';

class ThemeRowUploadScreen extends StatelessWidget {
  const ThemeRowUploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ThemeRowUploadController(
        service: R2UploadService(context.read<AuthSession>().client),
        appwrite: AppwriteService(),
      )..loadSavedRows(),
      child: const _ThemeRowUploadView(),
    );
  }
}

class _ThemeRowUploadView extends StatelessWidget {
  const _ThemeRowUploadView();

  void _notice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyUrl(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) _notice(context, 'Link copied');
  }

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uploads in progress'),
        content: const Text('Leaving now cancels the remaining uploads.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeRowUploadController>();
    return PopScope(
      canPop: !controller.uploading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Theme row images', style: Theme.of(context).appBarTheme.titleTextStyle),
          actions: [
            if (controller.hasFinished)
              IconButton(
                tooltip: 'Clear finished',
                onPressed: controller.uploading ? null : controller.clearFinished,
                icon: const Icon(Icons.playlist_remove),
              ),
          ],
        ),
        body: Consumer<AuthSession>(
          builder: (context, auth, _) {
            final session = auth.state;
            if (session.connectionState == ConnectionState.waiting && session.data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (session.data == null) {
              return UploadLoginPrompt(onLogin: () => showMovieLoginDialog(context));
            }
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    ThemePickerHeader(onError: (message) => _notice(context, message)),
                    if (controller.tasks.isEmpty)
                      const UploadEmptyState()
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.62,
                        ),
                        itemCount: controller.tasks.length,
                        itemBuilder: (context, index) {
                          final task = controller.tasks[index];
                          return ThemeUploadTile(
                            key: ObjectKey(task),
                            task: task,
                            onRemove: controller.uploading ? null : () => controller.remove(task),
                            onRetry: controller.uploading ? null : () => controller.retry(task),
                            onCopy: (url) => _copyUrl(context, url),
                          );
                        },
                      ),
                    const SavedRowsSection(),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: const ThemeSubmitBar(),
      ),
    );
  }
}
