import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:sqflite/sqflite.dart';

import 'package:ccse_prep/database/database_helper.dart';
import 'package:ccse_prep/providers/onboarding_provider.dart';
import 'package:ccse_prep/providers/quiz_session.dart';
import 'package:ccse_prep/repositories/achievement_checker.dart';
import 'package:ccse_prep/repositories/onboarding_repository.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/question_repository.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

final databaseProvider = FutureProvider<Database>((ref) async {
  return await DatabaseHelper.instance.database;
});

final questionRepositoryProvider = Provider<QuestionRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return QuestionRepository(db);
});

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return QuizRepository(db);
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return ProgressRepository(db);
});

final achievementCheckerProvider = Provider<AchievementChecker>((ref) {
  return AchievementChecker(
    progressRepo: ref.watch(progressRepositoryProvider),
    questionRepo: ref.watch(questionRepositoryProvider),
    quizRepo: ref.watch(quizRepositoryProvider),
  );
});

final quizSessionProvider = ChangeNotifierProvider<QuizSession>((ref) {
  return QuizSession(
    quizRepo: ref.watch(quizRepositoryProvider),
    progressRepo: ref.watch(progressRepositoryProvider),
    achievementChecker: ref.watch(achievementCheckerProvider),
  );
});

final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  throw UnimplementedError('Override in main with SharedPreferences');
});

final onboardingProvider = ChangeNotifierProvider<OnboardingNotifier>((ref) {
  throw UnimplementedError('Override in main with SharedPreferences');
});
