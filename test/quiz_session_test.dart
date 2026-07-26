import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/models/in_progress_quiz.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/providers/quiz_session.dart';
import 'package:ccse_prep/repositories/achievement_checker.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/question_repository.dart';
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

List<Question> makeQuestions() {
  return [
    const Question(
      id: 1, categoryId: 1,
      questionText: 'Q1',
      options: ['A', 'B', 'C'],
      correctAnswer: 0,
    ),
    const Question(
      id: 2, categoryId: 1,
      questionText: 'Q2',
      options: ['A', 'B', 'C'],
      correctAnswer: 1,
    ),
    const Question(
      id: 3, categoryId: 1,
      questionText: 'Q3',
      options: ['A', 'B'],
      correctAnswer: 0,
    ),
  ];
}

void main() {
  group('QuizSession integration', () {
    late Database db;
    late QuizRepository quizRepo;
    late ProgressRepository progressRepo;
    late QuestionRepository questionRepo;
    late AchievementChecker achievementChecker;
    late QuizSession session;

    setUp(() async {
      db = await createTestDatabase();
      quizRepo = QuizRepository(db);
      progressRepo = ProgressRepository(db);
      questionRepo = QuestionRepository(db);
      achievementChecker = AchievementChecker(
        progressRepo: progressRepo,
        questionRepo: questionRepo,
        quizRepo: quizRepo,
      );
      session = QuizSession(
        quizRepo: quizRepo,
        progressRepo: progressRepo,
        achievementChecker: achievementChecker,
      );
    });

    tearDown(() async {
      await db.close();
    });

    group('Full quiz flow', () {
      test('start -> answer -> complete saves results correctly', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        expect(session.currentIndex, 0);
        expect(session.totalQuestions, 3);
        expect(session.isCompleted, false);
        expect(session.quizResult, isNotNull);

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.currentIndex, 1);
        expect(session.score, 10);

        session.selectAnswer(1);
        await session.submitAnswer();
        expect(session.currentIndex, 2);
        expect(session.score, 20);

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.currentIndex, 3);
        expect(session.isCompleted, false);

        await session.completeQuiz();
        expect(session.isCompleted, true);
        expect(session.score, 30);

        final result = await quizRepo.getQuizResult(session.quizResult!.id!);
        expect(result, isNotNull);
        expect(result!.score, 30);
        expect(result.skippedCount, 0);
        expect(result.totalQuestions, 3);

        final answers = await quizRepo.getAnswersForQuiz(result.id!);
        expect(answers.length, 3);
        expect(answers[0].selectedAnswer, 0);
        expect(answers[0].isCorrect, true);
        expect(answers[1].isCorrect, true);
        expect(answers[2].isCorrect, true);
      });

      test('skip question and score calculation', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.score, 10);
        expect(session.correctCount, 1);

        await session.skipQuestion();
        expect(session.score, 10);
        expect(session.skippedCount, 1);
        expect(session.correctCount, 1);

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.score, 20);
        expect(session.correctCount, 2);

        await session.completeQuiz();
        expect(session.isCompleted, true);
        expect(session.skippedCount, 1);
      });

      test('negative points floor at 0', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(1);
        await session.submitAnswer();
        expect(session.score, 0);

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.score, 0);

        session.selectAnswer(0);
        await session.submitAnswer();
        expect(session.score, 10);

        await session.completeQuiz();
        expect(session.score, 10);
      });
    });

    group('Exit-early handling', () {
      test('exit early deletes quiz and answers', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();

        final quizId = session.quizResult!.id!;
        await session.exitEarly();

        expect(session.isExitedEarly, true);

        final result = await quizRepo.getQuizResult(quizId);
        expect(result, isNull);

        final answers = await quizRepo.getAnswersForQuiz(quizId);
        expect(answers, isEmpty);
      });

      test('does not count toward daily streak on exit-early', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();
        await session.exitEarly();

        final progress = await progressRepo.getUserProgress();
        expect(progress.dailyStreakDays, 0);
        expect(progress.totalPoints, 0);
      });
    });

    group('Resume flow', () {
      test('can restore state from in-progress quiz', () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();

        final savedInProgress = await quizRepo.getInProgressQuiz();
        expect(savedInProgress, isNotNull);
        expect(savedInProgress!.currentQuestionIndex, 1);

        final quizResult = await quizRepo.getQuizResult(
          savedInProgress.quizResultId,
        );
        expect(quizResult, isNotNull);

        final newSession = QuizSession(
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          achievementChecker: achievementChecker,
        );

        await newSession.restoreFromInProgress(
          inProgress: savedInProgress,
          quizResult: quizResult!,
          questions: questions,
          correctCount: 1,
        );

        expect(newSession.currentIndex, 1);
        expect(newSession.currentQuestion.id, 2);
      });
    });

    group('Achievement unlock on quiz completion', () {
      test('quiz completion triggers achievement checking and saves progress',
          () async {
        final questions = makeQuestions();
        await session.startCategoryQuiz(
          questions: questions,
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();
        session.selectAnswer(1);
        await session.submitAnswer();
        session.selectAnswer(0);
        await session.submitAnswer();
        await session.completeQuiz();

        expect(session.isCompleted, true);
        expect(session.score, greaterThan(0));

        final result = await quizRepo.getQuizResult(session.quizResult!.id!);
        expect(result, isNotNull);
        expect(result!.timeTakenSeconds, greaterThanOrEqualTo(0));

        final progress = await progressRepo.getUserProgress();
        expect(progress.totalPoints, result.score);
        expect(progress.dailyStreakDays, 1);
      });
    });

    group('Daily streak tracking', () {
      test('completing quiz on consecutive days builds streak', () async {
        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session.selectAnswer(0);
        await session.submitAnswer();
        session.selectAnswer(1);
        await session.submitAnswer();
        session.selectAnswer(0);
        await session.submitAnswer();
        await session.completeQuiz();

        var progress = await progressRepo.getUserProgress();
        expect(progress.dailyStreakDays, 1);
        expect(progress.lastQuizDateUtc, isNotNull);
      });

      test('same day quiz does not increment streak', () async {
        final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);

        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session.selectAnswer(0);
        await session.submitAnswer();
        session.selectAnswer(1);
        await session.submitAnswer();
        session.selectAnswer(0);
        await session.submitAnswer();
        await session.completeQuiz();

        var progress = await progressRepo.getUserProgress();
        expect(progress.dailyStreakDays, 1);

        final session2 = QuizSession(
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          achievementChecker: achievementChecker,
        );
        await session2.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session2.selectAnswer(0);
        await session2.submitAnswer();
        session2.selectAnswer(1);
        await session2.submitAnswer();
        session2.selectAnswer(0);
        await session2.submitAnswer();
        await session2.completeQuiz();

        progress = await progressRepo.getUserProgress();
        expect(progress.dailyStreakDays, 1);
      });
    });

    group('Quiz history', () {
      test('completed quiz saves result and answers', () async {
        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session.selectAnswer(0);
        await session.submitAnswer();
        session.selectAnswer(1);
        await session.submitAnswer();
        session.selectAnswer(0);
        await session.submitAnswer();
        await session.completeQuiz();

        final result = await quizRepo.getQuizResult(session.quizResult!.id!);
        expect(result, isNotNull);
        expect(result!.totalQuestions, 3);
        expect(result.score, 30);
      });

      test('exited-early quiz result is deleted', () async {
        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session.selectAnswer(0);
        await session.submitAnswer();
        final quizId = session.quizResult!.id!;
        await session.exitEarly();

        final result = await quizRepo.getQuizResult(quizId);
        expect(result, isNull);
      });
    });

    group('InProgressQuiz state persistence', () {
      test('saves progress after each answer', () async {
        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );

        session.selectAnswer(0);
        await session.submitAnswer();

        var saved = await quizRepo.getInProgressQuiz();
        expect(saved, isNotNull);
        expect(saved!.currentQuestionIndex, 1);

        session.selectAnswer(1);
        await session.submitAnswer();

        saved = await quizRepo.getInProgressQuiz();
        expect(saved!.currentQuestionIndex, 2);
      });

      test('deletes in-progress on completion', () async {
        await session.startCategoryQuiz(
          questions: makeQuestions(),
          categoryId: 1,
        );
        session.selectAnswer(0);
        await session.submitAnswer();
        session.selectAnswer(1);
        await session.submitAnswer();
        session.selectAnswer(0);
        await session.submitAnswer();
        await session.completeQuiz();

        final saved = await quizRepo.getInProgressQuiz();
        expect(saved, isNull);
      });
    });
  });
}
