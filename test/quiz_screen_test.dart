import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccse_prep/screens/quiz_screen.dart';
import 'mock_test_helpers.dart';

void main() {
  group('QuizScreen', () {
    late MockTestContext ctx;

    setUp(() async {
      ctx = await MockTestContext.create();
    });

    tearDown(() async {
      await ctx.dispose();
    });

    group('Category mode', () {
      Widget buildApp() => buildTestApp(
            overrides: ctx.overrides,
            screen: const QuizScreen(mode: 'category', categoryId: 1, questionCount: 3),
          );

      testWidgets('shows loading indicator initially', (tester) async {
        await tester.pumpWidget(buildApp());
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('displays question text and options after loading', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Omitir'), findsOneWidget);
        expect(find.text('Siguiente'), findsOneWidget);
        expect(find.textContaining('Pregunta 1 de'), findsOneWidget);
      });

      testWidgets('skip button is enabled before selecting an answer', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        final skipBtn = tester.widget<OutlinedButton>(
          find.byType(OutlinedButton),
        );
        expect(skipBtn.onPressed, isNotNull);
      });

      testWidgets('submit button is disabled when no answer selected', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        final submitBtn = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(submitBtn.onPressed, isNull);
      });

      testWidgets('skip button advances to next question when answer selected', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.byType(InkWell).first);
        await tester.pump();

        expect(find.text('Omitir'), findsOneWidget);
        await tester.tap(find.text('Omitir'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.textContaining('Pregunta 2 de'), findsOneWidget);
      });

      testWidgets('skip button advances to next question without selecting an answer', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.textContaining('Pregunta 1 de'), findsOneWidget);
        await tester.tap(find.text('Omitir'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.textContaining('Pregunta 2 de'), findsOneWidget);
      });

      testWidgets('shows progress header with question count', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.textContaining('Pregunta 1 de'), findsOneWidget);
        expect(find.textContaining('%'), findsOneWidget);
      });

      testWidgets('exit confirmation dialog appears when close button tapped', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();

        expect(find.text('¿Salir del quiz?'), findsOneWidget);
        expect(find.text('Tu progreso se perderá.'), findsOneWidget);
        expect(find.text('Cancelar'), findsOneWidget);
        expect(find.text('Salir'), findsOneWidget);
      });

      testWidgets('cancel button closes exit dialog', (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();
        expect(find.text('¿Salir del quiz?'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await tester.pump();

        expect(find.text('¿Salir del quiz?'), findsNothing);
        expect(find.text('Omitir'), findsOneWidget);
      });

      testWidgets('app bar shows Práctica title for category mode', (tester) async {
        await tester.pumpWidget(buildApp());
        expect(find.text('Práctica'), findsOneWidget);
      });

      testWidgets('app bar shows Simulacro title for simulation mode', (tester) async {
        final simApp = buildTestApp(
          overrides: ctx.overrides,
          screen: const QuizScreen(mode: 'simulation'),
        );
        await tester.pumpWidget(simApp);
        expect(find.text('Simulacro'), findsOneWidget);
      });

      testWidgets('last question shows Finalizar instead of Siguiente', (tester) async {
        final singleQApp = buildTestApp(
          overrides: ctx.overrides,
          screen: const QuizScreen(mode: 'category', categoryId: 1, questionCount: 1),
        );
        await tester.pumpWidget(singleQApp);
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Finalizar'), findsOneWidget);
        expect(find.text('Siguiente'), findsNothing);
      });
    });
  });
}
