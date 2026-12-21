abstract interface class LibraryPosterRepository {
  Future<List<String>> candidates({
    required int entryId,
    required String? failedUrl,
  });

  Future<void> save({
    required int entryId,
    required String? failedUrl,
    required String url,
  });
}
