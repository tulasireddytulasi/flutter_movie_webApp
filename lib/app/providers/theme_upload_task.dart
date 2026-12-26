import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

enum ThemeUploadStatus { ready, invalid, uploading, saving, done, failed, metadataFailed }

/// State of a single image in the theme-row upload queue. Same lifecycle as
/// [UploadTask] plus an editable [title] and a [metadataFailed] stage for when
/// the file reached R2 but the `theme_rows` insert did not.
class ThemeUploadTask extends ChangeNotifier {
  ThemeUploadTask({required this.name, required this.bytes, required this.contentType, String? error})
    : status = error == null ? ThemeUploadStatus.ready : ThemeUploadStatus.invalid,
      error = error {
    titleController = TextEditingController(text: _titleFromFilename(name));
    titleController.addListener(() => title = titleController.text.trim());
  }

  final String name;
  final Uint8List bytes;
  final String? contentType;
  late final TextEditingController titleController;
  String title = '';
  ThemeUploadStatus status;
  String? error;
  double progress = 0;
  String? url;
  String? imageKey;

  bool get isVideo => contentType?.startsWith('video/') ?? false;
  bool get canUpload =>
      status == ThemeUploadStatus.ready ||
      status == ThemeUploadStatus.failed ||
      status == ThemeUploadStatus.metadataFailed;
  bool get needsMetadataOnly => status == ThemeUploadStatus.metadataFailed;

  void update({ThemeUploadStatus? status, double? progress, String? error, String? url, String? imageKey}) {
    this.status = status ?? this.status;
    this.progress = progress ?? this.progress;
    this.error = error;
    this.url = url ?? this.url;
    this.imageKey = imageKey ?? this.imageKey;
    notifyListeners();
  }

  static String _titleFromFilename(String name) {
    final base = name.split(RegExp(r'[\\/]')).last;
    final dot = base.lastIndexOf('.');
    final stem = (dot > 0 ? base.substring(0, dot) : base).replaceAll(RegExp(r'[_-]+'), ' ').trim();
    if (stem.isEmpty) return '';
    return stem[0].toUpperCase() + stem.substring(1);
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }
}
