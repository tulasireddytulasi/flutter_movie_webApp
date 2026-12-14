import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/responses/r2_upload_service.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/providers/r2_upload_controller.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_empty_state.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_login_prompt.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_picker_header.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_submit_bar.dart';
import 'package:moviewebapp/app/views/r2_upload_screen/widgets/upload_tile.dart';
import 'package:provider/provider.dart';

class R2UploadScreen extends StatelessWidget {
  const R2UploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => R2UploadController(service: R2UploadService(context.read<AuthSession>().client)),
      child: const _R2UploadView(),
    );
  }
}

class _R2UploadView extends StatelessWidget {
  const _R2UploadView();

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
    final controller = context.watch<R2UploadController>();
    return PopScope(
      canPop: !controller.uploading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Upload media', style: Theme.of(context).appBarTheme.titleTextStyle),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    UploadPickerHeader(onError: (message) => _notice(context, message)),
                    Expanded(
                      child: controller.items.isEmpty
                          ? const UploadEmptyState()
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                              itemCount: controller.items.length,
                              itemBuilder: (context, index) {
                                final item = controller.items[index];
                                return UploadTile(
                                  key: ObjectKey(item),
                                  item: item,
                                  onRemove: controller.uploading ? null : () => controller.remove(item),
                                  onRetry: controller.uploading ? null : () => controller.retry(item),
                                  onCopy: (url) => _copyUrl(context, url),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: const UploadSubmitBar(),
      ),
    );
  }
}
