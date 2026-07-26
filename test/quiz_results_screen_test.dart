import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/models/user_progress.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/screens/quiz_results_screen.dart';
import 'mock_test_helpers.dart';

void main() {
  group('QuizResultsScreen', () {
    late MockTestContext ctx;

    setUp(() async {
      ctx = await MockTestContext.create();
    });

    tearDown(() async {
      await ctx.dispose();
    });

    Future<void> completeQuizWithResults({
      int correctAnswers = 2,
      int wrongAnswers = 0,
      int skippedAnswers = 0,
    }) async {
      final questions = [
        const Question(
          id: 1, categoryId: 1, questionText: 'Q1',
          options: ['A', 'B', 'C'], correctAnswer: 0,
        ),
        const Question(
          id: 2, categoryId: 1, questionText: 'Q2',
          options: ['A', 'B', 'C'], correctAnswer: 1,
        ),
        const Question(
          id: 3, categoryId: 1, questionText: 'Q3',
          options: ['A', 'B'], correctAnswer: 0,
        ),
      ];

      await ctx.session.startCategoryQuiz(
        questions: questions,
        categoryId: 1,
      );

      for (int i = 0; i < correctAnswers; i++) {
        ctx.session.selectAnswer(questions[i].correctAnswer);
        await ctx.session.submitAnswer();
      }
      for (int i = 0; i < wrongAnswers; i++) {
        final qIdx = correctAnswers + i;
        final wrongAnswer = (questions[qIdx].correctAnswer + 1) % questions[qIdx].options.length;
        ctx.session.selectAnswer(wrongAnswer);
        await ctx.session.submitAnswer();
      }
      for (int i = 0; i < skippedAnswers; i++) {
        await ctx.session.skipQuestion();
      }

      await ctx.session.completeQuiz();
    }

    Widget buildApp() => buildTestApp(
          overrides: ctx.overrides,
          screen: const QuizResultsScreen(),
        );

    testWidgets('shows no results message when session has no quiz result', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('No hay resultados'), findsOneWidget);
    });

    testWidgets('displays score after completed quiz', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      // Score is +10 for correct, -5 for wrong: 2*10 - 5 = 15
      expect(find.text('15'), findsOneWidget);
      expect(find.text('puntos'), findsOneWidget);
    });

    testWidgets('displays accuracy percentage', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.textContaining('% precisión'), findsOneWidget);
    });

    testWidgets('shows correct count stat', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Correctas'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
    });

    testWidgets('shows skipped count stat', (tester) async {
      await completeQuizWithResults(correctAnswers: 1, skippedAnswers: 1, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Omitidas'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
    });

    testWidgets('shows total questions stat', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Total'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('shows review answers button', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Revisar respuestas'), findsOneWidget);
      expect(find.byIcon(Icons.list_alt_outlined), findsOneWidget);
    });

    testWidgets('shows home button', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Volver al inicio'), findsOneWidget);
    });

    testWidgets('shows Results app bar title', (tester) async {
      await completeQuizWithResults(correctAnswers: 2, wrongAnswers: 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('Resultados'), findsOneWidget);
    });

    testWidgets('accuracy is 100% for all correct answers', (tester) async {
      await completeQuizWithResults(correctAnswers: 3);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.text('100% precisión'), findsOneWidget);
    });
  });
}
