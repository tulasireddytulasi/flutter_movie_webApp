import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart' as enums;
import 'package:moviewebapp/app/core/config/appwrite_config.dart';
import 'package:moviewebapp/app/views/md_editor/md_publish_repository.dart';

class AppwriteBlogPublisher implements MdPublishRepository {
  AppwriteBlogPublisher(this._functions);

  final Functions _functions;

  @override
  Future<MdPublication> publish({
    required String draftId,
    required int revision,
  }) async {
    final execution = await _functions.createExecution(
      functionId: AppwriteConfig.blogPublishFunctionId,
      xasync: false,
      method: enums.ExecutionMethod.pOST,
      body: jsonEncode({'draftId': draftId, 'revision': revision}),
      headers: {'Content-Type': 'application/json'},
    );
    Object? decoded;
    try {
      decoded = jsonDecode(execution.responseBody);
    } on FormatException {
      throw StateError('The publishing service returned an invalid response.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw StateError('The publishing service returned an invalid response.');
    }
    if (execution.responseStatusCode != 200) {
      final message = decoded['error'];
      throw StateError(
        message is String && message.isNotEmpty
            ? message
            : 'Publishing failed (${execution.responseStatusCode}).',
      );
    }
    final key = decoded['key'];
    final actualRevision = decoded['revision'];
    final slug = decoded['slug'];
    final alreadyPublished = decoded['alreadyPublished'];
    if (key is! String ||
        key != 'blog_files/$draftId/v$revision.json' ||
        actualRevision != revision ||
        slug is! String ||
        slug.isEmpty ||
        alreadyPublished is! bool) {
      throw StateError('The publishing service returned invalid metadata.');
    }
    return MdPublication(
      key: key,
      revision: revision,
      slug: slug,
      alreadyPublished: alreadyPublished,
    );
  }
}
