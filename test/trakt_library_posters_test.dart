import 'package:cronicle/core/database/app_database.dart';
import 'package:cronicle/features/library/data/trakt_library_posters.dart';
import 'package:cronicle/features/library/presentation/trakt_sync_service.dart';
import 'package:cronicle/features/trakt/data/datasources/trakt_api_datasource.dart';
import 'package:cronicle/shared/models/media_kind.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const stale = 'https://walter-r2.trakt.tv/old.webp';
const fresh = 'https://media.trakt.tv/movie/42/medium/poster.webp';
const alternate = 'https://media.trakt.tv/movie/42/medium/fanart.webp';

class _TraktApi extends TraktApiDatasource {
  _TraktApi() : super(Dio());

  Map<String, dynamic>? summary;
  final calls = <MediaKind>[];
  List<Map<String, dynamic>> watchedMovies = [];

  @override
  Future<Map<String, dynamic>?> fetchMovieSummary(int id) async {
    calls.add(MediaKind.movie);
    return summary;
  }

  @override
  Future<Map<String, dynamic>?> fetchShowSummary(int id) async {
    calls.add(MediaKind.tv);
    return summary;
  }

  @override
  Future<List<Map<String, dynamic>>> syncWatchedMovies(String token) async =>
      watchedMovies;

  @override
  Future<List<Map<String, dynamic>>> syncWatchedShows(String token) async => [];
}

void main() {
  late AppDatabase db;
  late _TraktApi api;
  late TraktLibraryPosters posters;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = _TraktApi();
    posters = TraktLibraryPosters(db, api);
  });
  tearDown(() => db.close());

  Future<int> insert(MediaKind kind, String? url) => db.upsertLibraryEntry(
    LibraryEntriesCompanion(
      kind: Value(kind.code),
      externalId: const Value('42'),
      title: const Value('Example'),
      posterUrl: Value(url),
      status: const Value('CURRENT'),
      score: const Value(80),
      progress: const Value(4),
      notes: const Value('Notes'),
      updatedAt: const Value(100),
    ),
  );

  test(
    'a broken movie poster yields fresh candidates, without writing yet',
    () async {
      final id = await insert(MediaKind.movie, stale);
      api.summary = {
        'coverImage': {'extraLarge': stale, 'large': fresh},
        'fanart': alternate,
      };

      expect(await posters.candidates(entryId: id, failedUrl: stale), [
        fresh,
        alternate,
      ]);
      expect(api.calls, [MediaKind.movie]);
      expect((await db.getLibraryEntryById(id))!.posterUrl, stale);
    },
  );

  test('a show without a poster can use the fanart from its summary', () async {
    final id = await insert(MediaKind.tv, null);
    api.summary = {'fanart': alternate};

    expect(await posters.candidates(entryId: id, failedUrl: null), [alternate]);
    expect(api.calls, [MediaKind.tv]);
  });

  test(
    'a summary with no new usable URL leaves the old poster alone',
    () async {
      final id = await insert(MediaKind.tv, stale);
      api.summary = {
        'coverImage': {'extraLarge': '  $stale', 'large': '/relative.webp'},
      };

      expect(await posters.candidates(entryId: id, failedUrl: stale), isEmpty);
      expect((await db.getLibraryEntryById(id))!.posterUrl, stale);
    },
  );

  test('other media kinds never trigger a request to Trakt', () async {
    final id = await insert(MediaKind.anime, null);

    expect(await posters.candidates(entryId: id, failedUrl: null), isEmpty);
    expect(api.calls, isEmpty);
  });

  test('saving a verified image changes only the poster', () async {
    final id = await insert(MediaKind.movie, stale);
    final before = (await db.getLibraryEntryById(id))!;
    await posters.save(entryId: id, failedUrl: stale, url: fresh);

    expect(
      await db.getLibraryEntryById(id),
      before.copyWith(posterUrl: const Value(fresh)),
    );
  });

  test(
    'a concurrent update cannot be overwritten by an older repair',
    () async {
      final id = await insert(MediaKind.movie, stale);
      await posters.save(entryId: id, failedUrl: stale, url: fresh);
      await posters.save(entryId: id, failedUrl: stale, url: alternate);

      expect(await posters.candidates(entryId: id, failedUrl: stale), [fresh]);
      expect(api.calls, isEmpty);
      expect((await db.getLibraryEntryById(id))!.posterUrl, fresh);
    },
  );

  test('the watched snapshot does not replace a saved poster', () async {
    final id = await insert(MediaKind.movie, fresh);
    api.watchedMovies = [
      {
        'plays': 1,
        'movie': {
          'title': 'Example',
          'ids': {'trakt': 42},
          'images': {'poster': stale},
        },
      },
    ];

    await importTraktWatchedToLocal(api: api, db: db, accessToken: 'test');
    expect((await db.getLibraryEntryById(id))!.posterUrl, fresh);
  });

  test('the watched snapshot can still fill a blank poster', () async {
    final id = await insert(MediaKind.movie, '');
    api.watchedMovies = [
      {
        'plays': 1,
        'movie': {
          'title': 'Example',
          'ids': {'trakt': 42},
          'images': {'poster': fresh},
        },
      },
    ];

    await importTraktWatchedToLocal(api: api, db: db, accessToken: 'test');
    expect((await db.getLibraryEntryById(id))!.posterUrl, fresh);
  });
}
