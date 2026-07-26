import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/models/achievement_definitions.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/models/user_progress.dart';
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

Future<void> seedTestData(Database db) async {
  await db.insert('Category', {
    'id': 1,
    'name': 'Gobierno',
    'shortName': 'government',
    'description': 'Test category',
    'questionCount': 2,
  });
  await db.insert('Category', {
    'id': 2,
    'name': 'Cultura',
    'shortName': 'culture',
    'description': 'Test category 2',
    'questionCount': 1,
  });

  await db.insert('Question', {
    'id': 1001,
    'categoryId': 1,
    'questionText': 'Q1',
    'options': '["A","B"]',
    'correctAnswer': 0,
  });
  await db.insert('Question', {
    'id': 1002,
    'categoryId': 1,
    'questionText': 'Q2',
    'options': '["A","B"]',
    'correctAnswer': 1,
  });
  await db.insert('Question', {
    'id': 1003,
    'categoryId': 2,
    'questionText': 'Q3',
    'options': '["A","B"]',
    'correctAnswer': 0,
  });
}

void main() {
  group('AchievementChecker', () {
    late Database db;
    late ProgressRepository progressRepo;
    late QuestionRepository questionRepo;
    late QuizRepository quizRepo;
    late AchievementChecker checker;
    late UserProgress defaultProgress;

    setUp(() async {
      db = await createTestDatabase();
      await seedTestData(db);
      progressRepo = ProgressRepository(db);
      questionRepo = QuestionRepository(db);
      quizRepo = QuizRepository(db);
      checker = AchievementChecker(
        progressRepo: progressRepo,
        questionRepo: questionRepo,
        quizRepo: quizRepo,
      );
      defaultProgress = await progressRepo.getUserProgress();
    });

    tearDown(() async {
      await db.close();
    });

    QuizResult _makeResult({
      int score = 100,
      int totalQuestions = 10,
      int skippedCount = 0,
      int timeTakenSeconds = 60,
      QuizMode mode = QuizMode.category,
    }) {
      return QuizResult(
        date: '2026-07-25T00:00:00Z',
        mode: mode,
        score: score,
        totalQuestions: totalQuestions,
        skippedCount: skippedCount,
        timeTakenSeconds: timeTakenSeconds,
      );
    }

    group('First Steps', () {
      test('unlocks when quiz is completed (timeTakenSeconds > 0)', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(timeTakenSeconds: 60),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.firstSteps));
      });

      test('does not unlock when timeTakenSeconds is 0', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(timeTakenSeconds: 0),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.firstSteps)));
      });

      test('does not unlock if already earned', () async {
        await progressRepo.saveAchievement(AchievementType.firstSteps);
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(timeTakenSeconds: 60),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.firstSteps)));
      });
    });

    group('Perfect Score', () {
      test('unlocks when score is 100% with min 10 questions', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 100,
            totalQuestions: 10,
            skippedCount: 0,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.perfectScore));
      });

      test('does not unlock when less than 10 questions', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 50,
            totalQuestions: 5,
            skippedCount: 0,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.perfectScore)));
      });

      test('does not unlock when score is not perfect', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 80,
            totalQuestions: 10,
            skippedCount: 0,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.perfectScore)));
      });

      test('does not unlock when all questions skipped', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 0,
            totalQuestions: 10,
            skippedCount: 10,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.perfectScore)));
      });
    });

    group('Category Master', () {
      test('unlocks when every question in a category is correct at least once',
          () async {
        await progressRepo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );
        await progressRepo.upsertQuestionStat(
          questionId: 1002, isCorrect: true, isSkipped: false,
        );

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.categoryMaster));
      });

      test('does not unlock when no category is fully mastered', () async {
        await progressRepo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );
        await progressRepo.upsertQuestionStat(
          questionId: 1002, isCorrect: false, isSkipped: false,
        );

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.categoryMaster)));
      });
    });

    group('Week Warrior', () {
      test('unlocks when daily streak is 7+ days', () async {
        final now = DateTime.now().toUtc().toIso8601String();
        await progressRepo.updateUserProgress(
          defaultProgress.copyWith(
            dailyStreakDays: 7,
            lastQuizDateUtc: now.substring(0, 10),
          ),
        );

        final progress = await progressRepo.getUserProgress();
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: progress,
        );
        expect(unlocked, contains(AchievementType.weekWarrior));
      });

      test('does not unlock when streak is less than 7', () async {
        final progress = await progressRepo.getUserProgress();
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: progress,
        );
        expect(unlocked, isNot(contains(AchievementType.weekWarrior)));
      });
    });

    group('Century Club', () {
      test('unlocks when total answered+skipped >= 100', () async {
        for (int i = 0; i < 100; i++) {
          await progressRepo.upsertQuestionStat(
            questionId: 1001, isCorrect: true, isSkipped: false,
          );
        }

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.centuryClub));
      });

      test('does not unlock when total < 100', () async {
        for (int i = 0; i < 50; i++) {
          await progressRepo.upsertQuestionStat(
            questionId: 1001, isCorrect: true, isSkipped: false,
          );
        }

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.centuryClub)));
      });
    });

    group('Exam Ready', () {
      test('unlocks after 10 simulation quizzes with 80%+ accuracy', () async {
        for (int i = 0; i < 10; i++) {
          final result = await quizRepo.createQuizResult(
            mode: QuizMode.simulation,
            totalQuestions: 10,
          );
          await quizRepo.updateQuizResult(result.copyWith(
            score: 80,
            timeTakenSeconds: 120,
            skippedCount: 0,
          ));
        }

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 80,
            totalQuestions: 10,
            mode: QuizMode.simulation,
            timeTakenSeconds: 120,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.examReady));
      });

      test('does not unlock with only category quizzes', () async {
        for (int i = 0; i < 10; i++) {
          final result = await quizRepo.createQuizResult(
            mode: QuizMode.category,
            categoryId: 1,
            totalQuestions: 10,
          );
          await quizRepo.updateQuizResult(result.copyWith(
            score: 80,
            timeTakenSeconds: 120,
            skippedCount: 0,
          ));
        }

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.examReady)));
      });

      test('does not unlock when accuracy < 80%', () async {
        for (int i = 0; i < 10; i++) {
          final result = await quizRepo.createQuizResult(
            mode: QuizMode.simulation,
            totalQuestions: 10,
          );
          await quizRepo.updateQuizResult(result.copyWith(
            score: 60,
            timeTakenSeconds: 120,
            skippedCount: 0,
          ));
        }

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.examReady)));
      });
    });

    group('checkNewAchievements', () {
      test('returns multiple newly unlocked achievements', () async {
        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 100,
            totalQuestions: 10,
            timeTakenSeconds: 60,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, contains(AchievementType.firstSteps));
        expect(unlocked, contains(AchievementType.perfectScore));
      });

      test('skips achievements that are already saved', () async {
        await progressRepo.saveAchievement(AchievementType.firstSteps);

        final unlocked = await checker.checkNewAchievements(
          quizResult: _makeResult(
            score: 100,
            totalQuestions: 10,
            timeTakenSeconds: 60,
          ),
          progress: defaultProgress,
        );
        expect(unlocked, isNot(contains(AchievementType.firstSteps)));
        expect(unlocked, contains(AchievementType.perfectScore));
      });
    });
  });
}
