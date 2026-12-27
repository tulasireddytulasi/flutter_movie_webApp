import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/core/responses/r2_upload_service.dart';
import 'package:moviewebapp/app/models/theme_row.dart';
import 'package:moviewebapp/app/providers/theme_upload_task.dart';

/// Owns the theme-row queue and the saved `theme_rows` list for the selected
/// theme: picking images, uploading them to the R2 posters folder and writing
/// the matching metadata rows. Widgets only read state and call intent methods.
class ThemeRowUploadController extends ChangeNotifier {
  ThemeRowUploadController({required R2UploadService service, required AppwriteService appwrite, ImagePicker? picker})
    : _service = service,
      _appwrite = appwrite,
      _picker = picker ?? ImagePicker();

  final R2UploadService _service;
  final AppwriteService _appwrite;
  final ImagePicker _picker;
  final List<ThemeUploadTask> tasks = [];

  /// Raw text of the theme-id field; the parsed value is [theme].
  String themeInput = '';
  List<ThemeRow>? savedRows;
  String? savedError;
  bool uploading = false;
  bool picking = false;
  bool loadingSaved = false;
  bool _disposed = false;
  int _savedRequestId = 0;

  int get pendingCount => tasks.where((task) => task.canUpload).length;
  bool get hasFinished => tasks.any((task) => task.status == ThemeUploadStatus.done);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Parsed theme id, or null when the input is empty or not a number.
  int? get theme => int.tryParse(themeInput.trim());

  void setThemeInput(String value) {
    final before = theme;
    themeInput = value;
    if (theme != before) loadSavedRows();
    _notify();
  }

  Future<void> loadSavedRows() async {
    final theme = this.theme;
    if (theme == null) {
      _savedRequestId++;
      savedRows = null;
      savedError = null;
      loadingSaved = false;
      return;
    }
    final requestId = ++_savedRequestId;
    loadingSaved = true;
    savedError = null;
    _notify();
    try {
      final rows = await _appwrite.fetchThemeRows(theme);
      if (requestId != _savedRequestId || _disposed) return;
      savedRows = rows.map(ThemeRow.fromJson).toList();
    } on AppwriteServiceException catch (error) {
      if (requestId != _savedRequestId || _disposed) return;
      savedError = error.message;
    } finally {
      if (requestId == _savedRequestId) loadingSaved = false;
      _notify();
    }
  }

  Future<String?> toggleRowActive(ThemeRow row) async {
    try {
      await _appwrite.updateThemeRowActive(rowId: row.id, isActive: !row.isActive);
      row.isActive = !row.isActive;
      _notify();
      return null;
    } on AppwriteServiceException catch (error) {
      return error.message;
    }
  }

  /// Reorders the saved list locally, then persists the new sort_order of the
  /// rows that moved. Returns an error message or null.
  Future<String?> reorderSavedRows(int oldIndex, int newIndex) async {
    final rows = savedRows;
    if (rows == null) return null;
    final moved = rows.removeAt(oldIndex);
    rows.insert(newIndex, moved);
    _notify();
    try {
      for (var i = 0; i < rows.length; i++) {
        if (rows[i].sortOrder != i) {
          await _appwrite.updateThemeRowSortOrder(rowId: rows[i].id, sortOrder: i);
        }
        rows[i].sortOrder = i;
      }
      return null;
    } on AppwriteServiceException catch (error) {
      loadSavedRows(); // revert to the server's order
      return error.message;
    }
  }

  /// Returns an error message to display, or null on success/cancel.
  Future<String?> pickGallery() => _pick(_picker.pickMultiImage);

  Future<String?> pickCameraPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.camera);
    return _pick(() async => file == null ? const [] : [file]);
  }

  Future<String?> _pick(Future<List<XFile>> Function() select) async {
    if (picking || _disposed) return null;
    picking = true;
    _notify();
    try {
      final files = await select();
      final picked = await Future.wait(
        files.map((file) async {
          final bytes = await file.readAsBytes();
          final contentType = R2UploadService.contentTypeFor(
            filename: file.name,
            pickerMimeType: file.mimeType,
            bytes: bytes,
          );
          final error = contentType?.startsWith('image/') != true
              ? 'Images only'
              : R2UploadService.validate(contentType: contentType, size: bytes.length);
          return ThemeUploadTask(
            name: file.name,
            bytes: bytes,
            contentType: contentType,
            error: error,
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

  Future<void> _upload(ThemeUploadTask task, int sortOrder) async {
    if (task.needsMetadataOnly) {
      await _saveMetadata(task, sortOrder);
      return;
    }
    task.update(status: ThemeUploadStatus.uploading, progress: 0);
    try {
      final result = await _service.upload(
        bytes: task.bytes,
        filename: task.name,
        contentType: task.contentType!,
        prefix: R2Config.postersFolder,
        onProgress: (value) => task.update(progress: value),
      );
      task.update(progress: 1, url: result.publicUrl ?? result.key, imageKey: result.key);
      await _saveMetadata(task, sortOrder);
    } on R2UploadException catch (error) {
      task.update(status: ThemeUploadStatus.failed, error: error.message);
    }
  }

  Future<void> _saveMetadata(ThemeUploadTask task, int sortOrder) async {
    task.update(status: ThemeUploadStatus.saving);
    try {
      await _appwrite.createThemeRow(
        title: task.title.isEmpty ? task.name : task.title,
        imageUrl: task.url ?? '',
        imageKey: task.imageKey ?? '',
        theme: theme!,
        sortOrder: sortOrder,
      );
      task.update(status: ThemeUploadStatus.done, progress: 1);
    } on AppwriteServiceException catch (error) {
      task.update(status: ThemeUploadStatus.metadataFailed, error: 'Saved to R2 but metadata failed: ${error.message}');
    }
  }

  // Upload one file at a time to keep memory and bandwidth predictable on phones.
  Future<void> uploadAll() async {
    if (uploading || _disposed || theme == null) return;
    uploading = true;
    _notify();
    int sortOrder = await _appwrite.nextThemeRowSortOrder(theme!).catchError((_) => -1);
    for (final task in tasks.where((task) => task.canUpload).toList()) {
      if (_disposed) return;
      await _upload(task, sortOrder < 0 ? 0 : sortOrder);
      if (sortOrder >= 0) sortOrder += 1;
    }
    uploading = false;
    loadSavedRows();
    _notify();
  }

  Future<void> retry(ThemeUploadTask task) async {
    if (uploading || _disposed || theme == null) return;
    uploading = true;
    _notify();
    final sortOrder = await _appwrite.nextThemeRowSortOrder(theme!).catchError((_) => 0);
    await _upload(task, sortOrder);
    uploading = false;
    loadSavedRows();
    _notify();
  }

  void remove(ThemeUploadTask task) {
    if (uploading) return;
    tasks.remove(task);
    task.dispose();
    _notify();
  }

  void clearFinished() {
    if (uploading) return;
    final finished = tasks.where((task) => task.status == ThemeUploadStatus.done).toList();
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
