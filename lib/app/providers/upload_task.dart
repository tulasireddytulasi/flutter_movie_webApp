import 'package:flutter/foundation.dart';

enum UploadTaskStatus { ready, invalid, uploading, done, failed }

/// State of a single file in the upload queue. Notifies only its own
/// listeners, so progress updates rebuild just that file's tile.
class UploadTask extends ChangeNotifier {
  UploadTask({required this.name, required this.bytes, required this.contentType, String? error})
    : status = error == null ? UploadTaskStatus.ready : UploadTaskStatus.invalid,
      error = error;

  final String name;
  final Uint8List bytes;
  final String? contentType;
  UploadTaskStatus status;
  String? error;
  double progress = 0;
  String? url;

  bool get isVideo => contentType?.startsWith('video/') ?? false;
  bool get canUpload => status == UploadTaskStatus.ready || status == UploadTaskStatus.failed;

  void update({UploadTaskStatus? status, double? progress, String? error, String? url}) {
    this.status = status ?? this.status;
    this.progress = progress ?? this.progress;
    this.error = error;
    this.url = url ?? this.url;
    notifyListeners();
  }
}
