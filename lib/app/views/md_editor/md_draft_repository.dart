import 'md_blog_details.dart';

final class MdDraftValidationException implements Exception {
  const MdDraftValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class MdDraft {
  const MdDraft({
    required this.id,
    required this.ownerId,
    required this.revision,
    required this.markdown,
    required this.details,
  });

  final String id;
  final String ownerId;
  final int revision;
  final String markdown;
  final MdBlogDetails details;
}

final class MdDraftSummary {
  const MdDraftSummary({required this.id, required this.title});

  final String id;
  final String title;
}

final class MdDraftPage {
  const MdDraftPage({required this.drafts, required this.nextCursor});

  final List<MdDraftSummary> drafts;
  final String? nextCursor;
}

abstract interface class MdDraftRepository {
  String newId();

  Future<MdDraftPage> list(String ownerId, {String? after});

  Future<MdDraft> read(String id);

  Future<MdDraft> save(MdDraft draft);
}
