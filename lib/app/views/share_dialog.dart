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

class _ShareDialogState extends State<ShareDialog> {
  Timer? _copiedTimer;
  bool _copied = false;
  bool _copying = false;
  String? _error;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    if (_copying) return;
    setState(() {
      _copying = true;
      _error = null;
    });
    try {
      await Clipboard.setData(ClipboardData(text: widget.url));
      if (!mounted) return;
      _copiedTimer?.cancel();
      setState(() => _copied = true);
      _copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _copied = false);
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to copy. Select and copy the link manually.',
        );
      }
    } finally {
      if (mounted) setState(() => _copying = false);
    }
  }

  void _open(Uri uri) {
    try {
      browser.openShareTab(uri);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Unable to open sharing. Please copy the link instead.',
        );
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
                    child: FilledButton.tonalIcon(
                      onPressed: _copying || _copied ? null : _copy,
                      icon: Icon(
                        _copied ? Icons.check : Icons.copy_outlined,
                        size: 18,
                      ),
                      label: Text(_copied ? 'Copied' : 'Copy'),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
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
