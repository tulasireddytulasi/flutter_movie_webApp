import 'package:flutter/foundation.dart';

enum UploadItemStatus { ready, invalid, uploading, done, failed }

class UploadItem extends ChangeNotifier {
  UploadItem({required this.name, required this.bytes, required this.contentType, String? error})
    : status = error == null ? UploadItemStatus.ready : UploadItemStatus.invalid,
      error = error;

  final String name;
  final Uint8List bytes;
  final String? contentType;
  UploadItemStatus status;
  String? error;
  double progress = 0;
  String? url;

  bool get isVideo => contentType?.startsWith('video/') ?? false;
  bool get canUpload => status == UploadItemStatus.ready || status == UploadItemStatus.failed;

  void update({UploadItemStatus? status, double? progress, String? error, String? url}) {
    this.status = status ?? this.status;
    this.progress = progress ?? this.progress;
    this.error = error;
    this.url = url ?? this.url;
    notifyListeners();
  }
}
