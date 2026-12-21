import 'package:cronicle/features/library/domain/completion_progress.dart';
import 'package:cronicle/shared/models/media_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isSingleUnit', () {
    test('las películas siempre son de una sola unidad', () {
      expect(CompletionProgress.isSingleUnit(MediaKind.movie, null), isTrue);
    });

    test('un anime de un episodio se trata como película', () {
      expect(CompletionProgress.isSingleUnit(MediaKind.anime, 1), isTrue);
      expect(CompletionProgress.isSingleUnit(MediaKind.anime, 12), isFalse);
      expect(CompletionProgress.isSingleUnit(MediaKind.anime, null), isFalse);
    });

    test('el resto de tipos con total 1 conserva el contador', () {
      expect(CompletionProgress.isSingleUnit(MediaKind.tv, 1), isFalse);
      expect(CompletionProgress.isSingleUnit(MediaKind.manga, 1), isFalse);
    });
  });

  group('singleUnitProgress', () {
    test('completada cuenta como vista', () {
      expect(CompletionProgress.singleUnitProgress('COMPLETED'), 1);
      expect(CompletionProgress.singleUnitProgress('completed'), 1);
    });

    test('cualquier otro estado deja el progreso a cero', () {
      for (final s in [
        'PLANNING',
        'CURRENT',
        'PAUSED',
        'DROPPED',
        'REPEATING',
      ]) {
        expect(CompletionProgress.singleUnitProgress(s), 0, reason: s);
      }
    });
  });

  group('lockedProgress', () {
    test('completado fija el progreso al total', () {
      expect(CompletionProgress.lockedProgress('COMPLETED', 24), 24);
    });

    test('sin total conocido o sin completar el contador queda libre', () {
      expect(CompletionProgress.lockedProgress('COMPLETED', null), isNull);
      expect(CompletionProgress.lockedProgress('COMPLETED', 0), isNull);
      expect(CompletionProgress.lockedProgress('CURRENT', 24), isNull);
    });
  });
}
