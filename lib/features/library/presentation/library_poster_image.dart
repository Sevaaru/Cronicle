import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cronicle/core/database/app_database.dart';
import 'package:cronicle/core/database/database_provider.dart';
import 'package:cronicle/core/network/connectivity_service.dart';
import 'package:cronicle/features/library/data/trakt_library_posters.dart';
import 'package:cronicle/features/library/domain/library_poster_repository.dart';
import 'package:cronicle/features/trakt/presentation/trakt_providers.dart';
import 'package:cronicle/shared/models/media_kind.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final libraryPosterRepositoryProvider = Provider<LibraryPosterRepository>(
  (ref) => TraktLibraryPosters(
    ref.watch(databaseProvider),
    ref.watch(traktApiProvider),
  ),
);

typedef _FailedPoster = ({int entryId, String? url});

final libraryPosterCandidatesProvider = FutureProvider.autoDispose
    .family<List<String>, _FailedPoster>((ref, failed) async {
      final repository = ref.watch(libraryPosterRepositoryProvider);
      final connectivity = ref.watch(connectivityServiceProvider);
      // Share recovery across views and avoid retrying on each scroll or rebuild.
      final link = ref.keepAlive();
      final expiry = Timer(const Duration(minutes: 2), link.close);
      ref.onDispose(expiry.cancel);
      if (!await connectivity.hasConnection) return const [];
      return repository.candidates(
        entryId: failed.entryId,
        failedUrl: failed.url,
      );
    });

class LibraryPosterImage extends StatelessWidget {
  const LibraryPosterImage({
    super.key,
    required this.entry,
    required this.fallback,
    this.placeholder,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  final LibraryEntry entry;
  final Widget fallback;
  final Widget? placeholder;
  final double? width;
  final double? height;
  final int? memCacheWidth;
  final int? memCacheHeight;

  Widget _image(
    String url, {
    required WidgetBuilder onError,
    ImageWidgetBuilder? imageBuilder,
  }) => CachedNetworkImage(
    imageUrl: url,
    width: width,
    height: height,
    fit: BoxFit.cover,
    memCacheWidth: memCacheWidth,
    memCacheHeight: memCacheHeight,
    placeholder: placeholder == null ? null : (_, _) => placeholder!,
    errorWidget: (context, _, _) => onError(context),
    imageBuilder: imageBuilder,
  );

  @override
  Widget build(BuildContext context) {
    final kind = MediaKind.fromCode(entry.kind);
    final url = entry.posterUrl?.trim();
    Widget recover(BuildContext context) {
      if (kind != MediaKind.movie && kind != MediaKind.tv) return fallback;
      final failed = (entryId: entry.id, url: entry.posterUrl);
      return _RecoveredPoster(
        key: ValueKey(failed),
        failed: failed,
        poster: this,
      );
    }

    return url == null || url.isEmpty
        ? recover(context)
        : _image(url, onError: recover);
  }
}

class _RecoveredPoster extends ConsumerStatefulWidget {
  const _RecoveredPoster({
    super.key,
    required this.failed,
    required this.poster,
  });

  final _FailedPoster failed;
  final LibraryPosterImage poster;

  @override
  ConsumerState<_RecoveredPoster> createState() => _RecoveredPosterState();
}

class _RecoveredPosterState extends ConsumerState<_RecoveredPoster> {
  String? _verifiedUrl;

  void _saveWhenLoaded(String url) {
    if (_verifiedUrl == url) return;
    _verifiedUrl = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_save(url));
    });
  }

  Future<void> _save(String url) async {
    try {
      await ref
          .read(libraryPosterRepositoryProvider)
          .save(
            entryId: widget.failed.entryId,
            failedUrl: widget.failed.url,
            url: url,
          );
    } on Exception {
      // The decoded image can still be displayed if the local write fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    final poster = widget.poster;
    final urls = ref
        .watch(libraryPosterCandidatesProvider(widget.failed))
        .asData
        ?.value;

    Widget candidate(int index) {
      if (urls == null || index >= urls.length) return poster.fallback;
      final url = urls[index];
      return poster._image(
        url,
        onError: (_) => candidate(index + 1),
        imageBuilder: (_, provider) {
          _saveWhenLoaded(url);
          return Image(
            image: provider,
            width: poster.width,
            height: poster.height,
            fit: BoxFit.cover,
          );
        },
      );
    }

    return candidate(0);
  }
}
