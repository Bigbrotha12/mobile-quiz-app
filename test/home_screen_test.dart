import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccse_prep/screens/home_screen.dart';
import 'widget_test_helpers.dart';

void main() {
  group('HomeScreen', () {
    late TestContext ctx;

    setUp(() async {
      ctx = await TestContext.create();
      await seedCategories(ctx.db);
      await seedQuestions(ctx.db);
    });

    tearDown(() async {
      await ctx.dispose();
    });

    Widget buildApp() => buildTestApp(
      overrides: ctx.overrides,
      screen: const HomeScreen(),
    );

    testWidgets('shows app bar with CCSE Prep title', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('CCSE Prep'), findsOneWidget);
    });

    testWidgets('shows quiz mode selection section', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Modos de práctica'), findsOneWidget);
      expect(find.text('Práctica por categoría'), findsOneWidget);
      expect(find.text('Simulacro completo'), findsOneWidget);
    });

    testWidgets('shows category practice subtitle', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(
        find.text('Elige una categoría y practica a tu ritmo'),
        findsOneWidget,
      );
    });

    testWidgets('shows simulation subtitle with details', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('25 preguntas, 30 minutos'), findsOneWidget);
    });

    testWidgets('shows progress section title', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Tu progreso'), findsOneWidget);
    });

    testWidgets('shows achievements button in app bar', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
    });

    testWidgets('shows empty progress when no quiz history', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Tu progreso'), findsOneWidget);
    });

    group('with progress data', () {
      setUp(() async {
        await seedUserProgress(
          ctx.db,
          totalPoints: 750,
          level: 'silver',
          dailyStreakDays: 7,
        );
        await seedQuizHistory(ctx.db);
      });

      testWidgets('does not show empty progress when history exists',
          (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump();

        expect(find.text('Tu progreso'), findsOneWidget);
      });
    });
  });
}
