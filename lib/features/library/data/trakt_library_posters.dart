import 'package:cronicle/core/database/app_database.dart';
import 'package:cronicle/features/library/domain/library_poster_repository.dart';
import 'package:cronicle/features/trakt/data/datasources/trakt_api_datasource.dart';
import 'package:cronicle/shared/models/media_kind.dart';

class TraktLibraryPosters implements LibraryPosterRepository {
  TraktLibraryPosters(this._db, this._api);

  final AppDatabase _db;
  final TraktApiDatasource _api;

  @override
  Future<List<String>> candidates({
    required int entryId,
    required String? failedUrl,
  }) async {
    final entry = await _db.getLibraryEntryById(entryId);
    if (entry == null) return const [];
    final kind = MediaKind.fromCode(entry.kind);
    final traktId = int.tryParse(entry.externalId);
    if ((kind != MediaKind.movie && kind != MediaKind.tv) ||
        traktId == null ||
        traktId <= 0) {
      return const [];
    }

    final current = _webUrl(entry.posterUrl);
    if (current != null && current != failedUrl?.trim()) return [current];

    final summary = kind == MediaKind.movie
        ? await _api.fetchMovieSummary(traktId)
        : await _api.fetchShowSummary(traktId);
    final cover = summary?['coverImage'];
    return {
      for (final image in [
        if (cover is Map) ...[cover['extraLarge'], cover['large']],
        summary?['fanart'],
      ])
        if (_webUrl(image) case final String url when url != failedUrl?.trim())
          url,
    }.toList(growable: false);
  }

  @override
  Future<void> save({
    required int entryId,
    required String? failedUrl,
    required String url,
  }) => _db.replaceLibraryPoster(
    entryId: entryId,
    expectedUrl: failedUrl,
    url: url,
  );
}

String? _webUrl(Object? raw) {
  if (raw is! String) return null;
  final url = raw.trim();
  final uri = Uri.tryParse(url);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return null;
  }
  return url;
}
