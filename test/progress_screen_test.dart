import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/screens/progress_screen.dart';
import 'mock_test_helpers.dart';

void main() {
  group('ProgressScreen', () {
    late MockTestContext ctx;

    setUp(() async {
      ctx = await MockTestContext.create();
    });

    tearDown(() async {
      await ctx.dispose();
    });

    group('Loading states', () {
      testWidgets('shows loading indicator when database is loading', (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            overrides: [
              databaseProvider.overrideWithValue(AsyncValue.loading()),
            ],
            screen: const ProgressScreen(),
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });
    });

    group('Error states', () {
      testWidgets('shows database error with retry button', (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            overrides: [
              databaseProvider.overrideWithValue(
                AsyncValue.error(Exception('DB error'), StackTrace.current),
              ),
            ],
            screen: const ProgressScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('Error al cargar la base de datos'), findsOneWidget);
        expect(find.text('Reintentar'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
      });

      testWidgets('retry button on error state is tappable', (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            overrides: [
              databaseProvider.overrideWithValue(
                AsyncValue.error(Exception('DB error'), StackTrace.current),
              ),
            ],
            screen: const ProgressScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('Reintentar'), findsOneWidget);
        await tester.tap(find.text('Reintentar'));
        await tester.pump();
      });
    });
  });
}
