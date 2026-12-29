import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart' as enums;
import 'package:appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:moviewebapp/app/core/responses/appwrite_blog_publisher.dart';

class _Functions extends Fake implements Functions {
  String? function;
  String? requestBody;
  bool? async;
  enums.ExecutionMethod? requestMethod;
  int responseStatus = 200;
  String response = jsonEncode({
    'key': 'blog_files/draft/v1.json',
    'revision': 1,
    'slug': 'draft-title',
    'alreadyPublished': false,
  });

  @override
  Future<models.Execution> createExecution({
    required String functionId,
    String? body,
    bool? xasync,
    String? path,
    enums.ExecutionMethod? method,
    Map? headers,
    String? scheduledAt,
  }) async {
    function = functionId;
    requestBody = body;
    async = xasync;
    requestMethod = method;
    return models.Execution.fromMap({
      'trigger': 'http',
      'status': 'completed',
      'responseStatusCode': responseStatus,
      'responseBody': response,
    });
  }
}

void main() {
  test(
    'sends a synchronous POST and validates the publication result',
    () async {
      final functions = _Functions();
      final result = await AppwriteBlogPublisher(
        functions,
      ).publish(draftId: 'draft', revision: 1);
      expect(functions.function, 'blog-publish');
      expect(functions.async, isFalse);
      expect(functions.requestMethod, enums.ExecutionMethod.pOST);
      expect(jsonDecode(functions.requestBody!), {
        'draftId': 'draft',
        'revision': 1,
      });
      expect(result.key, 'blog_files/draft/v1.json');
    },
  );

  test('surfaces errors and refuses mismatched metadata', () async {
    final functions = _Functions()
      ..responseStatus = 409
      ..response = jsonEncode({'error': 'Draft changed'});
    final publisher = AppwriteBlogPublisher(functions);
    await expectLater(
      publisher.publish(draftId: 'draft', revision: 1),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', 'Draft changed'),
      ),
    );
    functions
      ..responseStatus = 200
      ..response = jsonEncode({
        'key': 'blog_files/other/v1.json',
        'revision': 1,
        'slug': 'wrong',
        'alreadyPublished': false,
      });
    await expectLater(
      publisher.publish(draftId: 'draft', revision: 1),
      throwsStateError,
    );
  });
}
