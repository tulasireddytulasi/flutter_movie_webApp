final class MdPublication {
  const MdPublication({
    required this.key,
    required this.revision,
    required this.slug,
    required this.alreadyPublished,
  });

  final String key;
  final int revision;
  final String slug;
  final bool alreadyPublished;
}

abstract interface class MdPublishRepository {
  Future<MdPublication> publish({
    required String draftId,
    required int revision,
  });
}
