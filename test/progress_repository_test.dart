import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/models/daily_stats.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/question_stat.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';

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
  await db.insert('Category', {
    'id': 2,
    'name': 'Cultura',
    'shortName': 'culture',
    'description': 'Test category 2',
    'questionCount': 2,
  });

  await db.insert('Question', {
    'id': 1001,
    'categoryId': 1,
    'questionText': 'Question 1',
    'options': '["A","B","C"]',
    'correctAnswer': 0,
  });
  await db.insert('Question', {
    'id': 1002,
    'categoryId': 1,
    'questionText': 'Question 2',
    'options': '["A","B","C"]',
    'correctAnswer': 1,
  });
  await db.insert('Question', {
    'id': 1003,
    'categoryId': 2,
    'questionText': 'Question 3',
    'options': '["A","B"]',
    'correctAnswer': 0,
  });
}

void main() {
  group('ProgressRepository', () {
    late Database db;
    late ProgressRepository repo;

    setUp(() async {
      db = await createTestDatabase();
      await seedTestData(db);
      repo = ProgressRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    group('getUserProgress', () {
      test('returns default progress when no row exists', () async {
        final progress = await repo.getUserProgress();
        expect(progress.id, 1);
        expect(progress.totalPoints, 0);
        expect(progress.level, Level.bronze);
        expect(progress.correctStreak, 0);
        expect(progress.dailyStreakDays, 0);
      });

      test('returns existing progress row', () async {
        final now = DateTime.now().toUtc().toIso8601String();
        await db.insert('UserProgress', {
          'id': 1,
          'totalPoints': 500,
          'level': 'silver',
          'correctStreak': 3,
          'dailyStreakDays': 5,
          'lastQuizDateUtc': null,
          'questionsVersion': 1,
          'createdAt': now,
          'updatedAt': now,
        });

        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 500);
        expect(progress.level, Level.silver);
        expect(progress.correctStreak, 3);
        expect(progress.dailyStreakDays, 5);
      });
    });

    group('awardPoints', () {
      test('awards positive points and updates level', () async {
        await repo.awardPoints(100);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 100);
        expect(progress.level, Level.bronze);
      });

      test('promotes to silver at 500 points', () async {
        await repo.awardPoints(500);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 500);
        expect(progress.level, Level.silver);
      });

      test('promotes to gold at 1500 points', () async {
        await repo.awardPoints(1500);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 1500);
        expect(progress.level, Level.gold);
      });

      test('promotes to platinum at 3000 points', () async {
        await repo.awardPoints(3000);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 3000);
        expect(progress.level, Level.platinum);
      });

      test('point floor is 0 (cannot go negative)', () async {
        await repo.awardPoints(-100);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 0);
      });

      test('accumulates points across multiple awards', () async {
        await repo.awardPoints(250);
        await repo.awardPoints(300);
        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 550);
        expect(progress.level, Level.silver);
      });
    });

    group('updateCorrectStreak', () {
      test('increments on correct answer', () async {
        await repo.updateCorrectStreak(true);
        final progress = await repo.getUserProgress();
        expect(progress.correctStreak, 1);
      });

      test('resets on incorrect answer', () async {
        await repo.updateCorrectStreak(true);
        await repo.updateCorrectStreak(true);
        await repo.updateCorrectStreak(false);
        final progress = await repo.getUserProgress();
        expect(progress.correctStreak, 0);
      });

      test('accumulates consecutive correct answers', () async {
        for (int i = 0; i < 5; i++) {
          await repo.updateCorrectStreak(true);
        }
        final progress = await repo.getUserProgress();
        expect(progress.correctStreak, 5);
      });
    });

    group('updateDailyStreak', () {
      test('starts streak at 1 for first quiz', () async {
        await repo.updateDailyStreak('2026-07-25');
        final progress = await repo.getUserProgress();
        expect(progress.dailyStreakDays, 1);
        expect(progress.lastQuizDateUtc, '2026-07-25');
      });

      test('increments streak on consecutive day', () async {
        await repo.updateDailyStreak('2026-07-24');
        await repo.updateDailyStreak('2026-07-25');
        final progress = await repo.getUserProgress();
        expect(progress.dailyStreakDays, 2);
      });

      test('resets streak on day gap > 1', () async {
        await repo.updateDailyStreak('2026-07-20');
        await repo.updateDailyStreak('2026-07-25');
        final progress = await repo.getUserProgress();
        expect(progress.dailyStreakDays, 1);
      });

      test('does not increment for same day', () async {
        await repo.updateDailyStreak('2026-07-25');
        await repo.updateDailyStreak('2026-07-25');
        final progress = await repo.getUserProgress();
        expect(progress.dailyStreakDays, 1);
      });
    });

    group('upsertQuestionStat', () {
      test('creates new stat for first interaction', () async {
        await repo.upsertQuestionStat(
          questionId: 1001,
          isCorrect: true,
          isSkipped: false,
        );
        final stat = await repo.getQuestionStat(1001);
        expect(stat.timesAnswered, 1);
        expect(stat.timesCorrect, 1);
        expect(stat.timesSkipped, 0);
        expect(stat.lastInteracted, isNotNull);
      });

      test('increments existing stat on subsequent interaction', () async {
        await repo.upsertQuestionStat(
          questionId: 1001,
          isCorrect: true,
          isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1001,
          isCorrect: false,
          isSkipped: false,
        );
        final stat = await repo.getQuestionStat(1001);
        expect(stat.timesAnswered, 2);
        expect(stat.timesCorrect, 1);
        expect(stat.timesSkipped, 0);
      });

      test('tracks skipped questions correctly', () async {
        await repo.upsertQuestionStat(
          questionId: 1001,
          isCorrect: false,
          isSkipped: true,
        );
        final stat = await repo.getQuestionStat(1001);
        expect(stat.timesAnswered, 0);
        expect(stat.timesCorrect, 0);
        expect(stat.timesSkipped, 1);
      });
    });

    group('getAllQuestionStats', () {
      test('returns empty list when no stats exist', () async {
        final stats = await repo.getAllQuestionStats();
        expect(stats, isEmpty);
      });

      test('returns all question stats', () async {
        await repo.upsertQuestionStat(
          questionId: 1001,
          isCorrect: true,
          isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1002,
          isCorrect: false,
          isSkipped: false,
        );
        final stats = await repo.getAllQuestionStats();
        expect(stats.length, 2);
      });
    });

    group('getAccuracyByCategory', () {
      test('returns empty map when no stats', () async {
        final acc = await repo.getAccuracyByCategory();
        expect(acc, isEmpty);
      });

      test('calculates accuracy per category', () async {
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1002, isCorrect: false, isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1003, isCorrect: true, isSkipped: false,
        );

        final acc = await repo.getAccuracyByCategory();
        expect(acc[1], closeTo(0.5, 0.01));
        expect(acc[2], closeTo(1.0, 0.01));
      });
    });

    group('upsertDailyStats and getDailyStats', () {
      test('creates new daily stats row', () async {
        await repo.upsertDailyStats(
          date: '2026-07-25',
          answered: 10,
          correct: 8,
          skipped: 2,
          incrementQuizzes: true,
        );
        final stats = await repo.getDailyStats(days: 7);
        expect(stats.length, 1);
        expect(stats.first.totalAnswered, 10);
        expect(stats.first.totalCorrect, 8);
        expect(stats.first.totalSkipped, 2);
        expect(stats.first.quizzesCompleted, 1);
      });

      test('increments existing daily stats row', () async {
        await repo.upsertDailyStats(
          date: '2026-07-25',
          answered: 10,
          correct: 8,
          skipped: 2,
          incrementQuizzes: true,
        );
        await repo.upsertDailyStats(
          date: '2026-07-25',
          answered: 5,
          correct: 3,
          skipped: 1,
          incrementQuizzes: true,
        );
        final stats = await repo.getDailyStats(days: 7);
        expect(stats.length, 1);
        expect(stats.first.totalAnswered, 15);
        expect(stats.first.totalCorrect, 11);
        expect(stats.first.totalSkipped, 3);
        expect(stats.first.quizzesCompleted, 2);
      });
    });

    group('getWeakQuestions', () {
      test('returns questions missed 2+ times', () async {
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: false, isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: false, isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1002, isCorrect: true, isSkipped: false,
        );

        final weak = await repo.getWeakQuestions();
        expect(weak.length, 1);
        expect(weak.first.questionId, 1001);
      });
    });

    group('getOverallAccuracy', () {
      test('returns 0.0 when no stats', () async {
        final acc = await repo.getOverallAccuracy();
        expect(acc, 0.0);
      });

      test('calculates overall accuracy correctly', () async {
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );
        await repo.upsertQuestionStat(
          questionId: 1002, isCorrect: false, isSkipped: false,
        );
        final acc = await repo.getOverallAccuracy();
        expect(acc, closeTo(0.5, 0.01));
      });
    });

    group('achievements', () {
      test('saveAchievement creates new achievement', () async {
        await repo.saveAchievement('first_steps');
        final all = await repo.getAllAchievements();
        expect(all.length, 1);
        expect(all.first.achievementType, 'first_steps');
      });

      test('saveAchievement is idempotent', () async {
        await repo.saveAchievement('first_steps');
        await repo.saveAchievement('first_steps');
        final all = await repo.getAllAchievements();
        expect(all.length, 1);
      });

      test('hasAchievement returns false when absent', () async {
        final has = await repo.hasAchievement('first_steps');
        expect(has, false);
      });

      test('hasAchievement returns true when present', () async {
        await repo.saveAchievement('first_steps');
        final has = await repo.hasAchievement('first_steps');
        expect(has, true);
      });
    });

    group('resetQuestionStats', () {
      test('clears question stats, daily stats, answers, and quiz results',
          () async {
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );
        await repo.upsertDailyStats(
          date: '2026-07-25',
          answered: 10,
          correct: 8,
          skipped: 0,
        );
        await db.insert('QuizResult', {
          'date': '2026-07-25T00:00:00Z',
          'mode': 'category',
          'score': 50,
          'totalQuestions': 10,
          'timeTakenSeconds': 60,
          'skippedCount': 0,
        });
        await db.insert('QuestionAnswer', {
          'quizResultId': 1,
          'questionId': 1001,
          'selectedAnswer': 0,
          'isCorrect': 1,
          'isSkipped': 0,
        });

        await repo.resetQuestionStats();

        final stats = await repo.getAllQuestionStats();
        expect(stats.length, 1);
        expect(stats.first.timesAnswered, 0);
        expect(stats.first.timesCorrect, 0);
        expect(stats.first.timesSkipped, 0);

        final daily = await repo.getDailyStats(days: 7);
        expect(daily.length, 1);
        expect(daily.first.totalAnswered, 0);
        expect(daily.first.totalCorrect, 0);

        final quizResults = await db.query('QuizResult');
        expect(quizResults, isEmpty);

        final answers = await db.query('QuestionAnswer');
        expect(answers, isEmpty);
      });
    });

    group('resetAllProgress', () {
      test('resets everything including user progress and achievements',
          () async {
        await repo.awardPoints(3000);
        await repo.saveAchievement('first_steps');
        await repo.upsertQuestionStat(
          questionId: 1001, isCorrect: true, isSkipped: false,
        );

        await repo.resetAllProgress();

        final progress = await repo.getUserProgress();
        expect(progress.totalPoints, 0);
        expect(progress.level, Level.bronze);
        expect(progress.correctStreak, 0);
        expect(progress.dailyStreakDays, 0);

        final achievements = await repo.getAllAchievements();
        expect(achievements, isEmpty);
      });
    });

    group('getCategoryNames', () {
      test('returns category id to name map', () async {
        final names = await repo.getCategoryNames();
        expect(names[1], 'Gobierno');
        expect(names[2], 'Cultura');
      });
    });
  });
}
