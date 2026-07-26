import 'package:ccse_prep/models/achievement_definitions.dart';
import 'package:ccse_prep/models/question_stat.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/models/user_progress.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/question_repository.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

class AchievementChecker {
  final ProgressRepository progressRepo;
  final QuestionRepository questionRepo;
  final QuizRepository quizRepo;

  AchievementChecker({
    required this.progressRepo,
    required this.questionRepo,
    required this.quizRepo,
  });

  Future<List<String>> checkNewAchievements({
    required QuizResult quizResult,
    required UserProgress progress,
  }) async {
    final newlyUnlocked = <String>[];

    for (final achievementType in [
      AchievementType.firstSteps,
      AchievementType.perfectScore,
      AchievementType.categoryMaster,
      AchievementType.weekWarrior,
      AchievementType.centuryClub,
      AchievementType.examReady,
    ]) {
      final alreadyHas = await progressRepo.hasAchievement(achievementType);
      if (alreadyHas) continue;

      final unlocked = await _checkAchievement(
        achievementType,
        quizResult,
        progress,
      );
      if (unlocked) {
        await progressRepo.saveAchievement(achievementType);
        newlyUnlocked.add(achievementType);
      }
    }

    return newlyUnlocked;
  }

  Future<bool> _checkAchievement(
    String type,
    QuizResult quizResult,
    UserProgress progress,
  ) async {
    switch (type) {
      case AchievementType.firstSteps:
        return _checkFirstSteps(quizResult);
      case AchievementType.perfectScore:
        return _checkPerfectScore(quizResult);
      case AchievementType.categoryMaster:
        return await _checkCategoryMaster();
      case AchievementType.weekWarrior:
        return _checkWeekWarrior(progress);
      case AchievementType.centuryClub:
        return await _checkCenturyClub();
      case AchievementType.examReady:
        return await _checkExamReady();
      default:
        return false;
    }
  }

  bool _checkFirstSteps(QuizResult quizResult) {
    return quizResult.timeTakenSeconds > 0;
  }

  bool _checkPerfectScore(QuizResult quizResult) {
    if (quizResult.totalQuestions < 10) return false;
    final answered = quizResult.totalQuestions - quizResult.skippedCount;
    if (answered == 0) return false;
    final correct = quizResult.score ~/ 10;
    return correct == answered;
  }

  Future<bool> _checkCategoryMaster() async {
    final categories = await questionRepo.getAllCategories();
    for (final category in categories) {
      final questions = await questionRepo.getQuestionsByCategory(category.id);
      if (questions.isEmpty) continue;

      final stats = <QuestionStat>[];
      for (final question in questions) {
        final stat = await progressRepo.getQuestionStat(question.id);
        stats.add(stat);
      }

      final allCorrect = stats.every((s) => s.timesCorrect >= 1);
      if (allCorrect) return true;
    }
    return false;
  }

  bool _checkWeekWarrior(UserProgress progress) {
    return progress.dailyStreakDays >= 7;
  }

  Future<bool> _checkCenturyClub() async {
    final allStats = await progressRepo.getAllQuestionStats();
    final total = allStats.fold<int>(
      0,
      (sum, s) => sum + s.timesAnswered + s.timesSkipped,
    );
    return total >= 100;
  }

  Future<bool> _checkExamReady() async {
    final history = await quizRepo.getQuizHistory(limit: 100);
    final simulations = history.where((q) => q.mode == QuizMode.simulation);
    final highAccuracy = simulations.where((q) {
      final answered = q.totalQuestions - q.skippedCount;
      if (answered == 0) return false;
      final accuracy = q.score / (answered * 10);
      return accuracy >= 0.8;
    });
    return highAccuracy.length >= 10;
  }
}
