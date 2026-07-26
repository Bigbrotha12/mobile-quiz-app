import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/providers/quiz_session.dart';
import 'package:ccse_prep/repositories/achievement_checker.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/question_repository.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

Future<Database> createTestDatabase() async {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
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
}

Future<void> seedCategories(Database db) async {
  await db.insert('Category', {
    'id': 1,
    'name': 'Cultura Española',
    'shortName': 'Cultura',
    'description': 'Test category',
    'questionCount': 4,
  });
  await db.insert('Category', {
    'id': 2,
    'name': 'Geografía de España',
    'shortName': 'Geografía',
    'description': 'Test category',
    'questionCount': 2,
  });
}

Future<void> seedQuestions(Database db) async {
  final questions = [
    {'id': 1, 'categoryId': 1, 'questionText': '¿Cuál es la capital de España?',
     'options': jsonEncode(['Madrid', 'Barcelona', 'Sevilla']), 'correctAnswer': 0},
    {'id': 2, 'categoryId': 1, 'questionText': '¿En qué año se aprobó la Constitución?',
     'options': jsonEncode(['1978', '1982', '1975']), 'correctAnswer': 0},
    {'id': 3, 'categoryId': 1, 'questionText': '¿Cuál es el río más largo de España?',
     'options': jsonEncode(['Ebro', 'Tajo', 'Guadalquivir']), 'correctAnswer': 1},
    {'id': 4, 'categoryId': 1, 'questionText': '¿Quién pintó el Guernica?',
     'options': jsonEncode(['Dalí', 'Picasso', 'Velázquez']), 'correctAnswer': 1},
    {'id': 5, 'categoryId': 2, 'questionText': '¿Cuál es la montaña más alta de España?',
     'options': jsonEncode(['Mulhacén', 'Teide', 'Aneto']), 'correctAnswer': 1},
    {'id': 6, 'categoryId': 2, 'questionText': '¿En qué comunidad está Santiago de Compostela?',
     'options': jsonEncode(['Asturias', 'Galicia', 'Castilla y León']), 'correctAnswer': 1},
  ];
  for (final q in questions) {
    await db.insert('Question', q);
  }
}

Future<void> seedUserProgress(
  Database db, {
  int totalPoints = 200,
  String level = 'bronze',
  int dailyStreakDays = 3,
}) async {
  final now = DateTime.now().toUtc().toIso8601String();
  await db.insert('UserProgress', {
    'id': 1,
    'totalPoints': totalPoints,
    'level': level,
    'correctStreak': 0,
    'dailyStreakDays': dailyStreakDays,
    'lastQuizDateUtc': now.substring(0, 10),
    'questionsVersion': 1,
    'createdAt': now,
    'updatedAt': now,
  });
}

Future<void> seedQuestionStats(Database db) async {
  await db.insert('QuestionStat', {
    'questionId': 1, 'timesAnswered': 5, 'timesCorrect': 4,
    'timesSkipped': 0, 'lastInteracted': DateTime.now().toUtc().toIso8601String(),
  });
  await db.insert('QuestionStat', {
    'questionId': 2, 'timesAnswered': 5, 'timesCorrect': 4,
    'timesSkipped': 0, 'lastInteracted': DateTime.now().toUtc().toIso8601String(),
  });
  await db.insert('QuestionStat', {
    'questionId': 5, 'timesAnswered': 5, 'timesCorrect': 2,
    'timesSkipped': 0, 'lastInteracted': DateTime.now().toUtc().toIso8601String(),
  });
  await db.insert('QuestionStat', {
    'questionId': 6, 'timesAnswered': 4, 'timesCorrect': 1,
    'timesSkipped': 0, 'lastInteracted': DateTime.now().toUtc().toIso8601String(),
  });
}

Future<void> seedDailyStats(Database db) async {
  final now = DateTime.now().toUtc();
  for (int i = 0; i < 3; i++) {
    final date = now.subtract(Duration(days: i));
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    await db.insert('DailyStats', {
      'date': dateStr,
      'totalAnswered': 10 - i * 2,
      'totalCorrect': 8 - i * 2,
      'totalSkipped': 1,
      'quizzesCompleted': 1,
    });
  }
}

Future<void> seedQuizHistory(Database db, {int count = 2}) async {
  final now = DateTime.now().toUtc();
  for (int i = 0; i < count; i++) {
    final date = now.subtract(Duration(days: i));
    await db.insert('QuizResult', {
      'date': date.toIso8601String(),
      'mode': i == 0 ? 'simulation' : 'category',
      'categoryId': i == 0 ? null : 1,
      'score': 80 - i * 20,
      'totalQuestions': 10,
      'timeTakenSeconds': 300 + i * 60,
      'skippedCount': i,
    });
  }
}

class TestContext {
  final Database db;
  final QuestionRepository questionRepo;
  final QuizRepository quizRepo;
  final ProgressRepository progressRepo;
  final AchievementChecker achievementChecker;
  final QuizSession session;

  TestContext._({
    required this.db,
    required this.questionRepo,
    required this.quizRepo,
    required this.progressRepo,
    required this.achievementChecker,
    required this.session,
  });

  static Future<TestContext> create() async {
    final db = await createTestDatabase();
    final questionRepo = QuestionRepository(db);
    final quizRepo = QuizRepository(db);
    final progressRepo = ProgressRepository(db);
    final achievementChecker = AchievementChecker(
      progressRepo: progressRepo,
      questionRepo: questionRepo,
      quizRepo: quizRepo,
    );
    final session = QuizSession(
      quizRepo: quizRepo,
      progressRepo: progressRepo,
      achievementChecker: achievementChecker,
    );
    return TestContext._(
      db: db,
      questionRepo: questionRepo,
      quizRepo: quizRepo,
      progressRepo: progressRepo,
      achievementChecker: achievementChecker,
      session: session,
    );
  }

  get overrides => [
    databaseProvider.overrideWith((ref) async => db),
    questionRepositoryProvider.overrideWithValue(questionRepo),
    quizRepositoryProvider.overrideWithValue(quizRepo),
    progressRepositoryProvider.overrideWithValue(progressRepo),
    achievementCheckerProvider.overrideWithValue(achievementChecker),
    quizSessionProvider.overrideWith((ref) => session),
  ];

  Future<void> dispose() async {
    await db.close();
  }
}

GoRouter createTestRouter({
  required Widget initialScreen,
  String initialLocation = '/',
  Map<String, Widget Function()>? extraRoutes,
}) {
  final routes = [
    GoRoute(path: initialLocation, builder: (_, __) => initialScreen),
    GoRoute(
      path: '/quiz-results',
      builder: (_, __) => extraRoutes?['/quiz-results']?.call()
        ?? const Scaffold(body: Text('QuizResults')),
    ),
    GoRoute(
      path: '/quiz-review',
      builder: (_, __) => extraRoutes?['/quiz-review']?.call()
        ?? const Scaffold(body: Text('QuizReview')),
    ),
    GoRoute(
      path: '/category-select',
      builder: (_, __) => extraRoutes?['/category-select']?.call()
        ?? const Scaffold(body: Text('CategorySelect')),
    ),
    GoRoute(
      path: '/achievements',
      builder: (_, __) => extraRoutes?['/achievements']?.call()
        ?? const Scaffold(body: Text('Achievements')),
    ),
    GoRoute(
      path: '/quiz',
      builder: (_, __) => extraRoutes?['/quiz']?.call()
        ?? const Scaffold(body: Text('Quiz')),
    ),
    GoRoute(
      path: '/progress',
      builder: (_, __) => extraRoutes?['/progress']?.call()
        ?? const Scaffold(body: Text('Progress')),
    ),
  ];

  return GoRouter(
    initialLocation: initialLocation,
    routes: routes,
  );
}

Widget buildTestApp({
  required overrides,
  required Widget screen,
  Map<String, Widget Function()>? extraRoutes,
}) {
  final router = createTestRouter(
    initialScreen: screen,
    extraRoutes: extraRoutes,
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
    ),
  );
}

Future<void> pumpUntilLoaded(
  WidgetTester tester, {
  Finder? loadingIndicator,
  Finder? contentFinder,
  int maxPumps = 100,
}) async {
  final indicator = loadingIndicator ?? find.byType(CircularProgressIndicator);
  
  // First, pump a few times to let the widget tree settle
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  
  for (int i = 0; i < maxPumps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    
    // Check for error state first
    if (find.text('Error al cargar preguntas').evaluate().isNotEmpty) {
      throw Exception('Screen showed error state');
    }
    
    if (contentFinder != null) {
      if (contentFinder.evaluate().isNotEmpty) return;
    } else {
      if (indicator.evaluate().isEmpty) return;
    }
  }
  
  // If we get here, dump the widget tree for debugging
  debugDumpApp();
  throw Exception('Loading did not complete after $maxPumps pumps');
}
