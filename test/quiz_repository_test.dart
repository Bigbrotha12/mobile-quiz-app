import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/models/in_progress_quiz.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

Future<Database> createTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: kDatabaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Category (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            shortName TEXT NOT NULL,
            description TEXT NOT NULL,
            questionCount INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE Question (
            id INTEGER PRIMARY KEY,
            categoryId INTEGER NOT NULL,
            questionText TEXT NOT NULL,
            options TEXT NOT NULL,
            correctAnswer INTEGER NOT NULL,
            FOREIGN KEY (categoryId) REFERENCES Category(id)
          )
        ''');
        for (final stmt in kAppTableStatements) {
          await db.execute(stmt);
        }
        for (final stmt in kIndexStatements) {
          await db.execute(stmt);
        }
      },
    ),
  );
  return db;
}

Future<void> seedTestData(Database db) async {
  await db.insert('Category', {
    'id': 1,
    'name': 'Gobierno',
    'shortName': 'government',
    'description': 'Test category',
    'questionCount': 3,
  });

  await db.insert('Question', {
    'id': 1001,
    'categoryId': 1,
    'questionText': 'Question 1',
    'options': '["Option A","Option B","Option C"]',
    'correctAnswer': 0,
  });
  await db.insert('Question', {
    'id': 1002,
    'categoryId': 1,
    'questionText': 'Question 2',
    'options': '["Option A","Option B","Option C"]',
    'correctAnswer': 1,
  });
  await db.insert('Question', {
    'id': 1003,
    'categoryId': 1,
    'questionText': 'Question 3',
    'options': '["Option A","Option B"]',
    'correctAnswer': 0,
  });
}

void main() {
  group('QuizRepository', () {
    late Database db;
    late QuizRepository repo;

    setUp(() async {
      db = await createTestDatabase();
      await seedTestData(db);
      repo = QuizRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    group('createQuizResult', () {
      test('creates a category quiz result with correct defaults', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );

        expect(result.id, isNotNull);
        expect(result.mode, QuizMode.category);
        expect(result.categoryId, 1);
        expect(result.score, 0);
        expect(result.totalQuestions, 10);
        expect(result.timeTakenSeconds, 0);
        expect(result.skippedCount, 0);
        expect(result.date, isNotEmpty);
      });

      test('creates a simulation quiz result with null categoryId', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.simulation,
          totalQuestions: 25,
        );

        expect(result.mode, QuizMode.simulation);
        expect(result.categoryId, isNull);
        expect(result.totalQuestions, 25);
      });
    });

    group('updateQuizResult', () {
      test('updates score, timeTaken, and skippedCount', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );

        final updated = result.copyWith(
          score: 85,
          timeTakenSeconds: 120,
          skippedCount: 2,
        );
        await repo.updateQuizResult(updated);

        final fetched = await repo.getQuizResult(result.id!);
        expect(fetched, isNotNull);
        expect(fetched!.score, 85);
        expect(fetched.timeTakenSeconds, 120);
        expect(fetched.skippedCount, 2);
      });
    });

    group('saveAnswer and getAnswersForQuiz', () {
      test('saves and retrieves correct answers', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 3,
        );

        await repo.saveAnswer(
          const QuestionAnswer(
            quizResultId: 1,
            questionId: 1001,
            selectedAnswer: 0,
            isCorrect: true,
            isSkipped: false,
          ),
        );
        await repo.saveAnswer(
          const QuestionAnswer(
            quizResultId: 1,
            questionId: 1002,
            selectedAnswer: 0,
            isCorrect: false,
            isSkipped: false,
          ),
        );
        await repo.saveAnswer(
          const QuestionAnswer(
            quizResultId: 1,
            questionId: 1003,
            isSkipped: true,
          ),
        );

        final answers = await repo.getAnswersForQuiz(result.id!);
        expect(answers.length, 3);

        expect(answers[0].questionId, 1001);
        expect(answers[0].selectedAnswer, 0);
        expect(answers[0].isCorrect, true);
        expect(answers[0].isSkipped, false);

        expect(answers[1].questionId, 1002);
        expect(answers[1].selectedAnswer, 0);
        expect(answers[1].isCorrect, false);

        expect(answers[2].questionId, 1003);
        expect(answers[2].selectedAnswer, isNull);
        expect(answers[2].isCorrect, isNull);
        expect(answers[2].isSkipped, true);
      });
    });

    group('exit-early handling', () {
      test('deleteQuizAndAnswers removes quiz result and all answers',
          () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 3,
        );

        await repo.saveAnswer(
          const QuestionAnswer(
            quizResultId: 1,
            questionId: 1001,
            selectedAnswer: 0,
            isCorrect: true,
            isSkipped: false,
          ),
        );

        await repo.deleteQuizAndAnswers(result.id!);

        final fetchedResult = await repo.getQuizResult(result.id!);
        expect(fetchedResult, isNull);

        final answers = await repo.getAnswersForQuiz(result.id!);
        expect(answers, isEmpty);
      });
    });

    group('in-progress quiz', () {
      test('saves and retrieves in-progress quiz state', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.simulation,
          totalQuestions: 25,
        );

        await repo.saveInProgressQuiz(
          InProgressQuiz(
            quizResultId: result.id!,
            currentQuestionIndex: 5,
            quizStartTimeMs: 1000000,
            elapsedTimeBeforePauseMs: 500,
            lastUpdatedMs: 2000000,
          ),
        );

        final inProgress = await repo.getInProgressQuiz();
        expect(inProgress, isNotNull);
        expect(inProgress!.quizResultId, result.id);
        expect(inProgress.currentQuestionIndex, 5);
        expect(inProgress.quizStartTimeMs, 1000000);
        expect(inProgress.elapsedTimeBeforePauseMs, 500);
      });

      test('deleteInProgressQuiz removes the row', () async {
        final result = await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );

        await repo.saveInProgressQuiz(
          InProgressQuiz(
            quizResultId: result.id!,
            currentQuestionIndex: 3,
            quizStartTimeMs: 1000000,
            elapsedTimeBeforePauseMs: 0,
            lastUpdatedMs: 1000000,
          ),
        );

        await repo.deleteInProgressQuiz();

        final inProgress = await repo.getInProgressQuiz();
        expect(inProgress, isNull);
      });
    });

    group('quiz history', () {
      test('getQuizHistory returns completed quizzes ordered by date DESC',
          () async {
        await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );
        await repo.updateQuizResult(
          (await repo.getQuizResult(1))!.copyWith(
            score: 80,
            timeTakenSeconds: 120,
          ),
        );

        await repo.createQuizResult(
          mode: QuizMode.simulation,
          totalQuestions: 25,
        );
        await repo.updateQuizResult(
          (await repo.getQuizResult(2))!.copyWith(
            score: 200,
            timeTakenSeconds: 600,
          ),
        );

        final history = await repo.getQuizHistory();
        expect(history.length, 2);
        expect(history[0].id, 2);
        expect(history[1].id, 1);
      });

      test('getQuizHistory excludes incomplete quizzes (timeTakenSeconds=0)',
          () async {
        await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );
        await repo.updateQuizResult(
          (await repo.getQuizResult(1))!.copyWith(
            score: 50,
            timeTakenSeconds: 60,
          ),
        );

        await repo.createQuizResult(
          mode: QuizMode.category,
          categoryId: 1,
          totalQuestions: 10,
        );

        final history = await repo.getQuizHistory();
        expect(history.length, 1);
        expect(history[0].id, 1);
      });
    });
  });
}
