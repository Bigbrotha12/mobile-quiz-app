import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late String dbPath;

  setUpAll(() {
    sqfliteFfiInit();
    dbPath = '${databaseFactoryFfi.getDatabasesPath()}_migration_test.db';
  });

  tearDown(() async {
    await databaseFactoryFfi.deleteDatabase(dbPath);
  });

  group('Migration', () {
    test('schema v1 creates all required tables', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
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
            await db.execute('''
              CREATE TABLE IF NOT EXISTS QuizResult (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                date TEXT NOT NULL,
                mode TEXT NOT NULL,
                categoryId INTEGER,
                score INTEGER NOT NULL DEFAULT 0,
                totalQuestions INTEGER NOT NULL DEFAULT 0,
                timeTakenSeconds INTEGER NOT NULL DEFAULT 0,
                skippedCount INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS QuestionAnswer (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                quizResultId INTEGER NOT NULL,
                questionId INTEGER NOT NULL,
                selectedAnswer INTEGER,
                isCorrect INTEGER,
                isSkipped INTEGER NOT NULL DEFAULT 0,
                FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE,
                FOREIGN KEY (questionId) REFERENCES Question(id)
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS InProgressQuiz (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                quizResultId INTEGER NOT NULL,
                currentQuestionIndex INTEGER NOT NULL,
                quizStartTimeMs INTEGER NOT NULL,
                elapsedTimeBeforePauseMs INTEGER NOT NULL DEFAULT 0,
                lastUpdatedMs INTEGER NOT NULL,
                FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS DailyStats (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                date TEXT NOT NULL UNIQUE,
                totalAnswered INTEGER NOT NULL DEFAULT 0,
                totalCorrect INTEGER NOT NULL DEFAULT 0,
                totalSkipped INTEGER NOT NULL DEFAULT 0,
                quizzesCompleted INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS UserProgress (
                id INTEGER PRIMARY KEY,
                totalPoints INTEGER NOT NULL DEFAULT 0,
                level TEXT NOT NULL DEFAULT 'bronze',
                correctStreak INTEGER NOT NULL DEFAULT 0,
                dailyStreakDays INTEGER NOT NULL DEFAULT 0,
                lastQuizDateUtc TEXT,
                questionsVersion INTEGER NOT NULL DEFAULT 1,
                createdAt TEXT NOT NULL,
                updatedAt TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS Achievement (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                userId INTEGER NOT NULL DEFAULT 1,
                achievementType TEXT NOT NULL,
                unlockedAt TEXT NOT NULL,
                FOREIGN KEY (userId) REFERENCES UserProgress(id)
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS QuestionStat (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                questionId INTEGER NOT NULL UNIQUE,
                timesAnswered INTEGER NOT NULL DEFAULT 0,
                timesCorrect INTEGER NOT NULL DEFAULT 0,
                timesSkipped INTEGER NOT NULL DEFAULT 0,
                lastInteracted TEXT,
                FOREIGN KEY (questionId) REFERENCES Question(id)
              )
            ''');
          },
        ),
      );

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
      );
      final tableNames = tables.map((t) => t['name'] as String).toSet();

      expect(tableNames, contains('Category'));
      expect(tableNames, contains('Question'));
      expect(tableNames, contains('QuizResult'));
      expect(tableNames, contains('QuestionAnswer'));
      expect(tableNames, contains('InProgressQuiz'));
      expect(tableNames, contains('DailyStats'));
      expect(tableNames, contains('UserProgress'));
      expect(tableNames, contains('Achievement'));
      expect(tableNames, contains('QuestionStat'));

      await db.close();
    });

    test('migration from v1 to v2 preserves data', () async {
      var db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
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
            await db.execute('''
              CREATE TABLE IF NOT EXISTS QuizResult (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                date TEXT NOT NULL,
                mode TEXT NOT NULL,
                categoryId INTEGER,
                score INTEGER NOT NULL DEFAULT 0,
                totalQuestions INTEGER NOT NULL DEFAULT 0,
                timeTakenSeconds INTEGER NOT NULL DEFAULT 0,
                skippedCount INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS UserProgress (
                id INTEGER PRIMARY KEY,
                totalPoints INTEGER NOT NULL DEFAULT 0,
                level TEXT NOT NULL DEFAULT 'bronze',
                correctStreak INTEGER NOT NULL DEFAULT 0,
                dailyStreakDays INTEGER NOT NULL DEFAULT 0,
                lastQuizDateUtc TEXT,
                questionsVersion INTEGER NOT NULL DEFAULT 1,
                createdAt TEXT NOT NULL,
                updatedAt TEXT NOT NULL
              )
            ''');
          },
        ),
      );

      await db.insert('Category', {
        'id': 1,
        'name': 'Gobierno',
        'shortName': 'government',
        'description': 'Test',
        'questionCount': 2,
      });
      await db.insert('Question', {
        'id': 101,
        'categoryId': 1,
        'questionText': 'Q1',
        'options': '["A","B"]',
        'correctAnswer': 0,
      });
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('UserProgress', {
        'id': 1,
        'totalPoints': 100,
        'level': 'bronze',
        'correctStreak': 3,
        'dailyStreakDays': 2,
        'lastQuizDateUtc': '2026-07-25',
        'questionsVersion': 1,
        'createdAt': now,
        'updatedAt': now,
      });
      await db.close();

      db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 2,
          onUpgrade: (upgradeDb, oldVersion, newVersion) async {
            if (oldVersion < 2) {
              await upgradeDb.execute('''
                CREATE TABLE IF NOT EXISTS DailyStats (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  date TEXT NOT NULL UNIQUE,
                  totalAnswered INTEGER NOT NULL DEFAULT 0,
                  totalCorrect INTEGER NOT NULL DEFAULT 0,
                  totalSkipped INTEGER NOT NULL DEFAULT 0,
                  quizzesCompleted INTEGER NOT NULL DEFAULT 0
                )
              ''');
              await upgradeDb.execute('''
                CREATE TABLE IF NOT EXISTS Achievement (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  userId INTEGER NOT NULL DEFAULT 1,
                  achievementType TEXT NOT NULL,
                  unlockedAt TEXT NOT NULL,
                  FOREIGN KEY (userId) REFERENCES UserProgress(id)
                )
              ''');
              await upgradeDb.execute('''
                CREATE TABLE IF NOT EXISTS QuestionStat (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  questionId INTEGER NOT NULL UNIQUE,
                  timesAnswered INTEGER NOT NULL DEFAULT 0,
                  timesCorrect INTEGER NOT NULL DEFAULT 0,
                  timesSkipped INTEGER NOT NULL DEFAULT 0,
                  lastInteracted TEXT,
                  FOREIGN KEY (questionId) REFERENCES Question(id)
                )
              ''');
              await upgradeDb.execute('''
                CREATE TABLE IF NOT EXISTS QuestionAnswer (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  quizResultId INTEGER NOT NULL,
                  questionId INTEGER NOT NULL,
                  selectedAnswer INTEGER,
                  isCorrect INTEGER,
                  isSkipped INTEGER NOT NULL DEFAULT 0,
                  FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE,
                  FOREIGN KEY (questionId) REFERENCES Question(id)
                )
              ''');
              await upgradeDb.execute('''
                CREATE TABLE IF NOT EXISTS InProgressQuiz (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  quizResultId INTEGER NOT NULL,
                  currentQuestionIndex INTEGER NOT NULL,
                  quizStartTimeMs INTEGER NOT NULL,
                  elapsedTimeBeforePauseMs INTEGER NOT NULL DEFAULT 0,
                  lastUpdatedMs INTEGER NOT NULL,
                  FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE
                )
              ''');
            }
          },
        ),
      );

      final categories = await db.query('Category');
      expect(categories.length, 1);

      final questions = await db.query('Question');
      expect(questions.length, 1);

      final progress = await db.query('UserProgress');
      expect(progress.length, 1);
      expect(progress.first['totalPoints'], 100);
      expect(progress.first['correctStreak'], 3);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
      );
      final tableNames = tables.map((t) => t['name'] as String).toSet();
      expect(tableNames, contains('DailyStats'));
      expect(tableNames, contains('Achievement'));
      expect(tableNames, contains('QuestionStat'));
      expect(tableNames, contains('QuestionAnswer'));
      expect(tableNames, contains('InProgressQuiz'));

      await db.close();
    });
  });
}
