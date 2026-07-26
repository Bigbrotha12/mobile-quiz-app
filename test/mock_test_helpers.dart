import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/models/achievement.dart';
import 'package:ccse_prep/models/category.dart';
import 'package:ccse_prep/models/daily_stats.dart';
import 'package:ccse_prep/models/in_progress_quiz.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/models/question_stat.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/models/user_progress.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/providers/quiz_session.dart';
import 'package:ccse_prep/repositories/achievement_checker.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/question_repository.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

class MockQuestionRepository implements QuestionRepository {
  final List<Category> _categories;
  final List<Question> _questions;

  MockQuestionRepository({
    List<Category>? categories,
    List<Question>? questions,
  })  : _categories = categories ?? _defaultCategories,
        _questions = questions ?? _defaultQuestions;

  static final List<Category> _defaultCategories = [
    const Category(id: 1, name: 'Cultura Española', shortName: 'Cultura', description: 'Test category', questionCount: 4),
    const Category(id: 2, name: 'Geografía de España', shortName: 'Geografía', description: 'Test category', questionCount: 2),
  ];

  static final List<Question> _defaultQuestions = [
    const Question(id: 1, categoryId: 1, questionText: '¿Cuál es la capital de España?', options: ['Madrid', 'Barcelona', 'Sevilla'], correctAnswer: 0),
    const Question(id: 2, categoryId: 1, questionText: '¿En qué año se aprobó la Constitución?', options: ['1978', '1982', '1975'], correctAnswer: 0),
    const Question(id: 3, categoryId: 1, questionText: '¿Cuál es el río más largo de España?', options: ['Ebro', 'Tajo', 'Guadalquivir'], correctAnswer: 1),
    const Question(id: 4, categoryId: 1, questionText: '¿Quién pintó el Guernica?', options: ['Dalí', 'Picasso', 'Velázquez'], correctAnswer: 1),
    const Question(id: 5, categoryId: 2, questionText: '¿Cuál es la montaña más alta de España?', options: ['Mulhacén', 'Teide', 'Aneto'], correctAnswer: 1),
    const Question(id: 6, categoryId: 2, questionText: '¿En qué comunidad está Santiago de Compostela?', options: ['Asturias', 'Galicia', 'Castilla y León'], correctAnswer: 1),
  ];

  @override
  Future<List<Category>> getAllCategories() async => _categories;

  @override
  Future<Category?> getCategoryById(int id) async {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Question>> getQuestionsByCategory(int categoryId) async {
    return _questions.where((q) => q.categoryId == categoryId).toList();
  }

  @override
  Future<List<Question>> getRandomQuestionsByCategory(int categoryId, {int? limit}) async {
    final filtered = _questions.where((q) => q.categoryId == categoryId).toList();
    if (limit != null && limit < filtered.length) {
      return filtered.sublist(0, limit);
    }
    return filtered;
  }

  @override
  Future<Question?> getQuestionById(int id) async {
    try {
      return _questions.firstWhere((q) => q.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Question>> getQuestionsByIds(List<int> ids) async {
    return _questions.where((q) => ids.contains(q.id)).toList();
  }

  @override
  Future<int> getCategoryQuestionCount(int categoryId) async {
    return _questions.where((q) => q.categoryId == categoryId).length;
  }
}

class MockQuizRepository implements QuizRepository {
  final List<QuizResult> _quizHistory;
  int _nextQuizId = 1;

  MockQuizRepository({
    List<QuizResult>? quizHistory,
  }) : _quizHistory = quizHistory ?? [];

  @override
  Future<QuizResult> createQuizResult({
    required QuizMode mode,
    int? categoryId,
    required int totalQuestions,
  }) async {
    final result = QuizResult(
      id: _nextQuizId++,
      date: DateTime.now().toUtc().toIso8601String(),
      mode: mode,
      categoryId: categoryId,
      totalQuestions: totalQuestions,
    );
    return result;
  }

  @override
  Future<void> saveAnswer(QuestionAnswer answer) async {}

  @override
  Future<void> updateQuizResult(QuizResult result) async {}

  @override
  Future<QuizResult?> getQuizResult(int id) async {
    try {
      return _quizHistory.firstWhere((q) => q.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<QuestionAnswer>> getAnswersForQuiz(int quizResultId) async => [];

  @override
  Future<InProgressQuiz> saveInProgressQuiz(InProgressQuiz quiz) async => quiz;

  @override
  Future<InProgressQuiz?> getInProgressQuiz() async => null;

  @override
  Future<void> deleteInProgressQuiz() async {}

  @override
  Future<void> deleteQuizAndAnswers(int quizResultId) async {}

  @override
  Future<List<QuizResult>> getQuizHistory({int limit = 20, int offset = 0}) async {
    if (offset >= _quizHistory.length) return [];
    return _quizHistory.skip(offset).take(limit).toList();
  }

  @override
  Future<List<Question>> getQuestionsForSimulation({
    required Map<int, int> categoryDistribution,
    required QuestionFetcher fetcher,
  }) async {
    return [];
  }
}

class MockProgressRepository implements ProgressRepository {
  UserProgress _progress;
  final Map<int, QuestionStat> _questionStats;
  final List<DailyStats> _dailyStats;
  final Map<int, String> _categoryNames;
  final Map<int, double> _accuracyByCategory;
  final double _overallAccuracy;

  MockProgressRepository({
    UserProgress? progress,
    Map<int, QuestionStat>? questionStats,
    List<DailyStats>? dailyStats,
    Map<int, String>? categoryNames,
    Map<int, double>? accuracyByCategory,
    double? overallAccuracy,
  })  : _progress = progress ?? _defaultProgress,
        _questionStats = questionStats ?? {},
        _dailyStats = dailyStats ?? [],
        _categoryNames = categoryNames ?? {1: 'Cultura Española', 2: 'Geografía de España'},
        _accuracyByCategory = accuracyByCategory ?? {},
        _overallAccuracy = overallAccuracy ?? 0.0;

  static final UserProgress _defaultProgress = UserProgress(
    id: 1,
    totalPoints: 0,
    level: Level.bronze,
    correctStreak: 0,
    dailyStreakDays: 0,
    questionsVersion: 1,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  @override
  Future<UserProgress> getUserProgress() async => _progress;

  @override
  Future<UserProgress> updateUserProgress(UserProgress progress) async {
    _progress = progress;
    return progress;
  }

  @override
  Future<void> awardPoints(int points) async {
    final newPoints = (_progress.totalPoints + points).clamp(0, 999999);
    final newLevel = Level.fromPoints(newPoints);
    _progress = _progress.copyWith(totalPoints: newPoints, level: newLevel);
  }

  @override
  Future<void> updateCorrectStreak(bool isCorrect) async {
    _progress = _progress.copyWith(
      correctStreak: isCorrect ? _progress.correctStreak + 1 : 0,
    );
  }

  @override
  Future<void> updateDailyStreak(String todayUtc) async {}

  @override
  Future<QuestionStat> getQuestionStat(int questionId) async {
    return _questionStats[questionId] ?? QuestionStat(questionId: questionId);
  }

  @override
  Future<void> upsertQuestionStat({
    required int questionId,
    required bool isCorrect,
    required bool isSkipped,
  }) async {}

  @override
  Future<void> rollbackQuestionStat({
    required int questionId,
    required bool isCorrect,
    required bool isSkipped,
  }) async {}

  @override
  Future<List<QuestionStat>> getAllQuestionStats() async => _questionStats.values.toList();

  @override
  Future<Map<int, double>> getAccuracyByCategory() async {
    return _accuracyByCategory;
  }

  @override
  Future<void> upsertDailyStats({
    required String date,
    required int answered,
    required int correct,
    required int skipped,
    bool incrementQuizzes = false,
  }) async {}

  @override
  Future<List<DailyStats>> getDailyStats({int days = 7}) async => _dailyStats;

  @override
  Future<List<QuestionStat>> getWeakQuestions({int minMisses = 2}) async => [];

  @override
  Future<void> saveAchievement(String achievementType) async {}

  @override
  Future<List<Achievement>> getAllAchievements() async => [];

  @override
  Future<bool> hasAchievement(String achievementType) async => false;

  @override
  Future<double> getOverallAccuracy() async => _overallAccuracy;

  @override
  Future<Map<int, String>> getCategoryNames() async => _categoryNames;

  @override
  Future<List<Map<String, dynamic>>> getWeakQuestionsWithText({int minMisses = 2}) async => [];

  @override
  Future<void> resetQuestionStats() async {}

  @override
  Future<void> resetAllProgress() async {
    _progress = _defaultProgress;
  }
}

class MockAchievementChecker implements AchievementChecker {
  @override
  final ProgressRepository progressRepo;
  @override
  final QuestionRepository questionRepo;
  @override
  final QuizRepository quizRepo;

  MockAchievementChecker({
    ProgressRepository? progressRepo,
    QuestionRepository? questionRepo,
    QuizRepository? quizRepo,
  })  : progressRepo = progressRepo ?? MockProgressRepository(),
        questionRepo = questionRepo ?? MockQuestionRepository(),
        quizRepo = quizRepo ?? MockQuizRepository();

  @override
  Future<List<String>> checkNewAchievements({
    required QuizResult quizResult,
    required UserProgress progress,
  }) async => [];
}

class MockTestContext {
  final MockQuestionRepository questionRepo;
  final MockQuizRepository quizRepo;
  final MockProgressRepository progressRepo;
  final MockAchievementChecker achievementChecker;
  final QuizSession session;
  final Database db;

  MockTestContext._({
    required this.questionRepo,
    required this.quizRepo,
    required this.progressRepo,
    required this.achievementChecker,
    required this.session,
    required this.db,
  });

  static Future<MockTestContext> create({
    MockQuestionRepository? questionRepo,
    MockQuizRepository? quizRepo,
    MockProgressRepository? progressRepo,
  }) async {
    sqfliteFfiInit();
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
            CREATE TABLE QuizResult (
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
            CREATE TABLE QuestionAnswer (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              quizResultId INTEGER NOT NULL,
              questionId INTEGER NOT NULL,
              selectedAnswer INTEGER,
              isCorrect INTEGER,
              isSkipped INTEGER NOT NULL DEFAULT 0,
              FOREIGN KEY (quizResultId) REFERENCES QuizResult(id)
            )
          ''');
          await db.execute('''
            CREATE TABLE InProgressQuiz (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              quizResultId INTEGER NOT NULL,
              currentQuestionIndex INTEGER NOT NULL,
              quizStartTimeMs INTEGER NOT NULL,
              elapsedTimeBeforePauseMs INTEGER NOT NULL DEFAULT 0,
              isPaused INTEGER NOT NULL DEFAULT 0,
              pauseStartMs INTEGER,
              lastUpdatedMs INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE UserProgress (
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
            CREATE TABLE QuestionStat (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              questionId INTEGER NOT NULL UNIQUE,
              timesAnswered INTEGER NOT NULL DEFAULT 0,
              timesCorrect INTEGER NOT NULL DEFAULT 0,
              timesSkipped INTEGER NOT NULL DEFAULT 0,
              lastInteracted TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE DailyStats (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL UNIQUE,
              totalAnswered INTEGER NOT NULL DEFAULT 0,
              totalCorrect INTEGER NOT NULL DEFAULT 0,
              totalSkipped INTEGER NOT NULL DEFAULT 0,
              quizzesCompleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE Achievement (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              userId INTEGER NOT NULL DEFAULT 1,
              achievementType TEXT NOT NULL,
              unlockedAt TEXT NOT NULL
            )
          ''');
        },
      ),
    );

    final questionRepoInstance = questionRepo ?? MockQuestionRepository();
    final quizRepoInstance = quizRepo ?? MockQuizRepository();
    final progressRepoInstance = progressRepo ?? MockProgressRepository();
    final achievementChecker = MockAchievementChecker(
      progressRepo: progressRepoInstance,
      questionRepo: questionRepoInstance,
      quizRepo: quizRepoInstance,
    );
    final session = QuizSession(
      quizRepo: quizRepoInstance,
      progressRepo: progressRepoInstance,
      achievementChecker: achievementChecker,
    );
    return MockTestContext._(
      questionRepo: questionRepoInstance,
      quizRepo: quizRepoInstance,
      progressRepo: progressRepoInstance,
      achievementChecker: achievementChecker,
      session: session,
      db: db,
    );
  }

  get overrides => [
        databaseProvider.overrideWithValue(AsyncValue.data(db)),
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
      builder: (_, __) => extraRoutes?['/quiz-results']?.call() ?? const Scaffold(body: Text('QuizResults')),
    ),
    GoRoute(
      path: '/quiz-review',
      builder: (_, __) => extraRoutes?['/quiz-review']?.call() ?? const Scaffold(body: Text('QuizReview')),
    ),
    GoRoute(
      path: '/category-select',
      builder: (_, __) => extraRoutes?['/category-select']?.call() ?? const Scaffold(body: Text('CategorySelect')),
    ),
    GoRoute(
      path: '/achievements',
      builder: (_, __) => extraRoutes?['/achievements']?.call() ?? const Scaffold(body: Text('Achievements')),
    ),
    GoRoute(
      path: '/quiz',
      builder: (_, __) => extraRoutes?['/quiz']?.call() ?? const Scaffold(body: Text('Quiz')),
    ),
    GoRoute(
      path: '/progress',
      builder: (_, __) => extraRoutes?['/progress']?.call() ?? const Scaffold(body: Text('Progress')),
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
