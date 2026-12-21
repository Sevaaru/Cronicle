import 'package:cronicle/shared/models/media_kind.dart';

/// How progress follows the status: single-unit entries (movies, one-episode
/// anime such as AniList films) have no counter, and a completed entry counts
/// every unit while it stays completed.
abstract final class CompletionProgress {
  static bool isCompleted(String status) => status.toUpperCase() == 'COMPLETED';

  static bool isSingleUnit(MediaKind kind, int? totalEpisodes) =>
      kind == MediaKind.movie ||
      (kind == MediaKind.anime && totalEpisodes == 1);

  static int singleUnitProgress(String status) => isCompleted(status) ? 1 : 0;

  /// Progress forced by the status, or null when the counter is free to edit.
  static int? lockedProgress(String status, int? total) =>
      isCompleted(status) && total != null && total > 0 ? total : null;
}
