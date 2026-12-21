import 'package:cronicle/core/storage/shared_preferences_provider.dart';
import 'package:cronicle/features/library/presentation/library_page.dart';
import 'package:cronicle/features/settings/presentation/app_defaults_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const cases = {
    ScoringSystem.point100: '90',
    ScoringSystem.point10Decimal: '9.0',
    ScoringSystem.point10: '9',
    ScoringSystem.point5: '5',
    ScoringSystem.point3: '3',
  };

  for (final entry in cases.entries) {
    testWidgets('Cover shows only the number for ${entry.key.name}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'scoring_system': entry.key.id});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: LibraryCoverScore(score: 90),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text(entry.value));
      expect(text.style?.backgroundColor, isNull);
      expect(find.byType(DecoratedBox), findsNothing);
      expect(find.byType(CustomPaint), findsNothing);
      expect(find.byType(Icon), findsNothing);
    });
  }
}
