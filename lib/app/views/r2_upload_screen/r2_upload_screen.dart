import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/core/responses/r2_upload_service.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:provider/provider.dart';

enum _UploadStatus { ready, invalid, uploading, done, failed }

class _UploadItem extends ChangeNotifier {
  _UploadItem({required this.name, required this.bytes, required this.contentType, String? error})
    : status = error == null ? _UploadStatus.ready : _UploadStatus.invalid,
      error = error;

  final String name;
  final Uint8List bytes;
  final String? contentType;
  _UploadStatus status;
  String? error;
  double progress = 0;
  String? url;

  bool get isVideo => contentType?.startsWith('video/') ?? false;
  bool get canUpload => status == _UploadStatus.ready || status == _UploadStatus.failed;

  void update({_UploadStatus? status, double? progress, String? error, String? url}) {
    this.status = status ?? this.status;
    this.progress = progress ?? this.progress;
    this.error = error;
    this.url = url ?? this.url;
    notifyListeners();
  }
}

class R2UploadScreen extends StatefulWidget {
  const R2UploadScreen({super.key});

  @override
  State<R2UploadScreen> createState() => _R2UploadScreenState();
}

class _R2UploadScreenState extends State<R2UploadScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<_UploadItem> _items = [];
  late final R2UploadService _service;
  bool _uploading = false;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _service = R2UploadService(context.read<AuthSession>().client);
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  int get _pendingCount => _items.where((item) => item.canUpload).length;

  Future<void> _pick(Future<List<XFile>> Function() pick) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final files = await pick();
      final items = <_UploadItem>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        final contentType = R2UploadService.contentTypeFor(
          filename: file.name,
          pickerMimeType: file.mimeType,
          bytes: bytes,
        );
        items.add(
          _UploadItem(
            name: file.name,
            bytes: bytes,
            contentType: contentType,
            error: R2UploadService.validate(contentType: contentType, size: bytes.length),
          ),
        );
      }
      if (mounted) setState(() => _items.addAll(items));
    } catch (error) {
      _notice('Could not open the picker: $error');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<List<XFile>> _single(Future<XFile?> pick) async {
    final file = await pick;
    return file == null ? const [] : [file];
  }

  Future<void> _upload(_UploadItem item) async {
    item.update(status: _UploadStatus.uploading, progress: 0);
    try {
      final result = await _service.upload(
        bytes: item.bytes,
        filename: item.name,
        contentType: item.contentType!,
        onProgress: (value) => item.update(progress: value),
      );
      item.update(status: _UploadStatus.done, progress: 1, url: result.publicUrl ?? result.key);
    } on R2UploadException catch (error) {
      item.update(status: _UploadStatus.failed, error: error.message);
    }
  }

  // Upload one file at a time to keep memory and bandwidth predictable on phones.
  Future<void> _uploadAll() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    for (final item in _items.where((item) => item.canUpload).toList()) {
      if (!mounted) return;
      await _upload(item);
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _retry(_UploadItem item) async {
    setState(() => _uploading = true);
    await _upload(item);
    if (mounted) setState(() => _uploading = false);
  }

  void _remove(_UploadItem item) {
    setState(() => _items.remove(item));
    item.dispose();
  }

  void _clearFinished() {
    final finished = _items.where((item) => item.status == _UploadStatus.done).toList();
    setState(() => _items.removeWhere(finished.contains));
    for (final item in finished) {
      item.dispose();
    }
  }

  Future<void> _copyUrl(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    _notice('Link copied');
  }

  void _notice(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmLeave() async {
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
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasFinished = _items.any((item) => item.status == _UploadStatus.done);
    return PopScope(
      canPop: !_uploading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Upload media', style: Theme.of(context).appBarTheme.titleTextStyle),
          actions: [
            if (hasFinished)
              IconButton(
                tooltip: 'Clear finished',
                onPressed: _uploading ? null : _clearFinished,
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
            if (session.data == null) return _LoginPrompt(onLogin: () => showMovieLoginDialog(context));
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    Expanded(child: _items.isEmpty ? const _EmptyState() : _buildGrid()),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: _items.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: _uploading || _pendingCount == 0 ? null : _uploadAll,
                    icon: _uploading
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(_uploading ? 'Uploading…' : 'Upload all ($_pendingCount)'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final canUseCamera = _picker.supportsImageSource(ImageSource.camera);
    final disabled = _picking || _uploading;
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
                onPressed: disabled ? null : () => _pick(_picker.pickMultipleMedia),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
              if (canUseCamera) ...[
                OutlinedButton.icon(
                  onPressed: disabled ? null : () => _pick(() => _single(_picker.pickImage(source: ImageSource.camera))),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Photo'),
                ),
                OutlinedButton.icon(
                  onPressed: disabled ? null : () => _pick(() => _single(_picker.pickVideo(source: ImageSource.camera))),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Video'),
                ),
              ],
              if (_picking) const Padding(padding: EdgeInsets.all(10), child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        return _UploadTile(
          key: ObjectKey(item),
          item: item,
          onRemove: _uploading ? null : () => _remove(item),
          onRetry: _uploading ? null : () => _retry(item),
          onCopy: _copyUrl,
        );
      },
    );
  }
}

class _UploadTile extends StatelessWidget {
  const _UploadTile({super.key, required this.item, this.onRemove, this.onRetry, required this.onCopy});

  final _UploadItem item;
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
          _UploadStatus.ready => ('Ready', theme.colorScheme.onSurfaceVariant),
          _UploadStatus.invalid => (item.error ?? 'Not supported', theme.colorScheme.error),
          _UploadStatus.uploading => ('Uploading ${(item.progress * 100).round()}%', theme.colorScheme.primary),
          _UploadStatus.done => ('Uploaded', Colors.green),
          _UploadStatus.failed => (item.error ?? 'Failed', theme.colorScheme.error),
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
                    _Preview(item: item),
                    if (item.status == _UploadStatus.done)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(child: Icon(Icons.check_circle, color: Colors.greenAccent, size: 40)),
                      ),
                    if (item.status != _UploadStatus.uploading && item.status != _UploadStatus.done)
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
                    if (item.status == _UploadStatus.uploading)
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
                        _UploadStatus.failed => TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                        _UploadStatus.done when item.url != null => TextButton.icon(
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

class _Preview extends StatelessWidget {
  const _Preview({required this.item});

  final _UploadItem item;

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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_upload_outlined, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text('No files selected', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Pick images or videos to upload.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text('Log in to upload media', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            FilledButton(onPressed: onLogin, child: const Text('Login')),
          ],
        ),
      ),
    );
  }
}
