import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:moviewebapp/app/core/config/r2_config.dart';

class R2UploadException implements Exception {
  const R2UploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef R2UploadResult = ({String key, String? publicUrl});

class R2UploadService {
  R2UploadService(Client appwriteClient) : _account = Account(appwriteClient);

  final Account _account;
  String? _jwt;
  DateTime _jwtExpiry = DateTime.fromMillisecondsSinceEpoch(0);

  static const _chunkSize = 64 * 1024;

  /// Detects a content type from the picker's MIME type, the file name and the first bytes,
  /// normalised to the names the Worker accepts.
  static String? contentTypeFor({required String filename, String? pickerMimeType, required Uint8List bytes}) {
    final header = bytes.length > 32 ? bytes.sublist(0, 32) : bytes;
    final detected =
        (pickerMimeType?.isNotEmpty == true ? pickerMimeType : null) ?? lookupMimeType(filename, headerBytes: header);
    return switch (detected?.toLowerCase()) {
      'image/jpg' || 'image/pjpeg' => 'image/jpeg',
      'video/mov' => 'video/quicktime',
      final type => type,
    };
  }

  /// Returns a reason the file would be rejected, or null when it can be uploaded.
  static String? validate({required String? contentType, required int size}) {
    if (contentType == null || !R2Config.allowedTypes.contains(contentType)) {
      return 'File type not supported';
    }
    final limit = contentType.startsWith('video/') ? R2Config.maxVideoBytes : R2Config.maxImageBytes;
    if (size > limit) return 'Too large (max ${limit ~/ (1024 * 1024)} MB)';
    if (size <= 0) return 'File is empty';
    return null;
  }

  Future<R2UploadResult> upload({
    required Uint8List bytes,
    required String filename,
    required String contentType,
    String? prefix,
    ValueChanged<double>? onProgress,
  }) async {
    final client = http.Client();
    try {
      final signed = await _sign(
        client,
        filename: filename,
        contentType: contentType,
        size: bytes.length,
        prefix: prefix,
      );
      await _put(client, Uri.parse(signed['uploadUrl'] as String), bytes, contentType, onProgress);
      onProgress?.call(1);
      return (key: signed['key'] as String, publicUrl: signed['publicUrl'] as String?);
    } on R2UploadException {
      rethrow;
    } on AppwriteException catch (error) {
      throw R2UploadException(error.code == 401 ? 'Please log in again' : 'Could not verify login');
    } catch (error) {
      debugPrint('R2 upload error: $error');
      throw const R2UploadException('Network error. Check your connection and retry');
    } finally {
      client.close();
    }
  }

  // Appwrite JWTs last 15 minutes; reuse one for 10 to avoid a request per file.
  Future<String> _jwtToken() async {
    if (_jwt != null && DateTime.now().isBefore(_jwtExpiry)) return _jwt!;
    final jwt = await _account.createJWT();
    _jwt = jwt.jwt;
    _jwtExpiry = DateTime.now().add(const Duration(minutes: 10));
    return _jwt!;
  }

  Future<Map<String, dynamic>> _sign(
    http.Client client, {
    required String filename,
    required String contentType,
    required int size,
    String? prefix,
  }) async {
    final response = await client.post(
      Uri.parse('${R2Config.signerUrl}/sign'),
      headers: {'Authorization': 'Bearer ${await _jwtToken()}', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'filename': filename,
        'contentType': contentType,
        'size': size,
        if (prefix != null) 'prefix': prefix,
      }),
    );
    final body = _decode(response.body);
    if (response.statusCode == 401) _jwt = null;
    if (response.statusCode != 200) {
      throw R2UploadException(body['error']?.toString() ?? 'Upload service error (${response.statusCode})');
    }
    return body;
  }

  // Streams the bytes so progress follows what has actually been handed to the network.
  Future<void> _put(
    http.Client client,
    Uri uploadUrl,
    Uint8List bytes,
    String contentType,
    ValueChanged<double>? onProgress,
  ) async {
    final request = http.StreamedRequest('PUT', uploadUrl)
      ..contentLength = bytes.length
      ..headers['Content-Type'] = contentType;
    final sending = request.sink.addStream(_chunks(bytes, onProgress)).then((_) => request.sink.close());
    final response = await client.send(request);
    await sending;
    if (response.statusCode != 200) {
      final detail = await response.stream.bytesToString();
      debugPrint('R2 upload failed (${response.statusCode}): $detail');
      throw R2UploadException('Upload failed (${response.statusCode})');
    }
  }

  Stream<List<int>> _chunks(Uint8List bytes, ValueChanged<double>? onProgress) async* {
    for (var offset = 0; offset < bytes.length; offset += _chunkSize) {
      final end = math.min(offset + _chunkSize, bytes.length);
      yield Uint8List.sublistView(bytes, offset, end);
      // Hold the last few percent until R2 confirms the upload.
      onProgress?.call(end / bytes.length * 0.95);
    }
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }
}
