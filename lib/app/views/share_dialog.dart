import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/utils/browser_share.dart'
    if (dart.library.js_interop) 'package:moviewebapp/app/core/utils/browser_share_web.dart'
    as browser;

class ShareDialog extends StatefulWidget {
  const ShareDialog({super.key, required this.url, this.text = ''});

  final String url;
  final String text;

  static Future<void> show(
    BuildContext context, {
    required String url,
    String text = '',
  }) async {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: ThemeData.from(
          colorScheme: Theme.of(context).colorScheme,
          textTheme: Theme.of(context).textTheme,
          useMaterial3: true,
        ),
        child: ShareDialog(url: url, text: text),
      ),
    );
  }

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

enum _CopyStatus { idle, copying, copied }

class _ShareDialogState extends State<ShareDialog> {
  Timer? _copiedTimer;
  final _copyStatus = ValueNotifier(_CopyStatus.idle);
  final _error = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _copyStatus.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    if (_copyStatus.value != _CopyStatus.idle) return;
    _copyStatus.value = _CopyStatus.copying;
    _error.value = null;
    try {
      await Clipboard.setData(ClipboardData(text: widget.url));
      if (!mounted) return;
      _copiedTimer?.cancel();
      _copyStatus.value = _CopyStatus.copied;
      _copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) _copyStatus.value = _CopyStatus.idle;
      });
    } catch (_) {
      if (mounted) {
        _error.value = 'Unable to copy. Select and copy the link manually.';
        _copyStatus.value = _CopyStatus.idle;
      }
    }
  }

  void _open(Uri uri) {
    try {
      browser.openShareTab(uri);
    } catch (_) {
      if (mounted) {
        _error.value = 'Unable to open sharing. Please copy the link instead.';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = [
      widget.text,
      widget.url,
    ].where((value) => value.isNotEmpty).join('\n');
    final destinations = <({String label, IconData icon, Uri uri})>[
      (
        label: 'WhatsApp',
        icon: Icons.chat_outlined,
        uri: Uri.https('wa.me', '/', {'text': message}),
      ),
      (
        label: 'X (Twitter)',
        icon: Icons.alternate_email,
        uri: Uri.https('twitter.com', '/intent/tweet', {
          'url': widget.url,
          'text': widget.text,
        }),
      ),
      (
        label: 'LinkedIn',
        icon: Icons.work_outline,
        uri: Uri.https('www.linkedin.com', '/sharing/share-offsite/', {
          'url': widget.url,
        }),
      ),
    ];
    return AlertDialog(
      icon: const Icon(Icons.share_outlined),
      title: const Text('Share this page'),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Share with your network or copy the link.'),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final destination in destinations)
                  OutlinedButton.icon(
                    onPressed: () => _open(destination.uri),
                    icon: Icon(destination.icon, size: 18),
                    label: Text(destination.label),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Page link', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    widget.url,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ValueListenableBuilder<_CopyStatus>(
                      valueListenable: _copyStatus,
                      builder: (context, status, child) =>
                          FilledButton.tonalIcon(
                            onPressed: status == _CopyStatus.idle
                                ? _copy
                                : null,
                            icon: Icon(
                              status == _CopyStatus.copied
                                  ? Icons.check
                                  : Icons.copy_outlined,
                              size: 18,
                            ),
                            label: Text(
                              status == _CopyStatus.copied ? 'Copied' : 'Copy',
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _error,
              builder: (context, error, child) => error == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error, style: TextStyle(color: colors.error)),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
