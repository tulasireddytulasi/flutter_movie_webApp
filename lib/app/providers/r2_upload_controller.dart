import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:moviewebapp/app/core/responses/r2_upload_service.dart';
import 'package:moviewebapp/app/providers/upload_task.dart';

/// Owns the upload queue: picking files, validating them and sending them
/// one at a time through [R2UploadService]. Widgets only read state and call
/// intent methods; all service and picker details stay here.
class R2UploadController extends ChangeNotifier {
  R2UploadController({required R2UploadService service, ImagePicker? picker})
    : _service = service,
      _picker = picker ?? ImagePicker();

  final R2UploadService _service;
  final ImagePicker _picker;
  final List<UploadTask> tasks = [];
  bool uploading = false;
  bool picking = false;
  bool _disposed = false;

  bool get supportsCamera => _picker.supportsImageSource(ImageSource.camera);
  int get pendingCount => tasks.where((task) => task.canUpload).length;
  bool get hasFinished => tasks.any((task) => task.status == UploadTaskStatus.done);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Returns an error message to display, or null on success/cancel.
  Future<String?> pickGallery() => _pick(_picker.pickMultipleMedia);

  Future<String?> pickCameraPhoto() => _pick(() => _single(_picker.pickImage(source: ImageSource.camera)));

  Future<String?> pickCameraVideo() => _pick(() => _single(_picker.pickVideo(source: ImageSource.camera)));

  Future<List<XFile>> _single(Future<XFile?> pick) async {
    final file = await pick;
    return file == null ? const [] : [file];
  }

  Future<String?> _pick(Future<List<XFile>> Function() select) async {
    if (picking || _disposed) return null;
    picking = true;
    _notify();
    try {
      final files = await select();
      // Read and validate the picked files in parallel.
      final picked = await Future.wait(
        files.map((file) async {
          final bytes = await file.readAsBytes();
          final contentType = R2UploadService.contentTypeFor(
            filename: file.name,
            pickerMimeType: file.mimeType,
            bytes: bytes,
          );
          return UploadTask(
            name: file.name,
            bytes: bytes,
            contentType: contentType,
            error: R2UploadService.validate(contentType: contentType, size: bytes.length),
          );
        }),
      );
      tasks.addAll(picked);
      return null;
    } catch (error) {
      return 'Could not open the picker: $error';
    } finally {
      picking = false;
      _notify();
    }
  }

  Future<void> _upload(UploadTask task) async {
    task.update(status: UploadTaskStatus.uploading, progress: 0);
    try {
      final result = await _service.upload(
        bytes: task.bytes,
        filename: task.name,
        contentType: task.contentType!,
        onProgress: (value) => task.update(progress: value),
      );
      task.update(status: UploadTaskStatus.done, progress: 1, url: result.publicUrl ?? result.key);
    } on R2UploadException catch (error) {
      task.update(status: UploadTaskStatus.failed, error: error.message);
    }
  }

  // Upload one file at a time to keep memory and bandwidth predictable on phones.
  Future<void> uploadAll() async {
    if (uploading || _disposed) return;
    uploading = true;
    _notify();
    for (final task in tasks.where((task) => task.canUpload).toList()) {
      if (_disposed) return;
      await _upload(task);
    }
    uploading = false;
    _notify();
  }

  Future<void> retry(UploadTask task) async {
    if (uploading || _disposed) return;
    uploading = true;
    _notify();
    await _upload(task);
    uploading = false;
    _notify();
  }

  void remove(UploadTask task) {
    if (uploading) return;
    tasks.remove(task);
    task.dispose();
    _notify();
  }

  void clearFinished() {
    if (uploading) return;
    final finished = tasks.where((task) => task.status == UploadTaskStatus.done).toList();
    tasks.removeWhere(finished.contains);
    for (final task in finished) {
      task.dispose();
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final task in tasks) {
      task.dispose();
    }
    super.dispose();
  }
}
