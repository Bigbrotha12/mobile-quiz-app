import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:ccse_prep/models/in_progress_quiz.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/repositories/achievement_checker.dart';
import 'package:ccse_prep/repositories/progress_repository.dart';
import 'package:ccse_prep/repositories/quiz_repository.dart';

class QuizSessionState {
  final QuizResult? quizResult;
  final List<Question> questions;
  final int currentIndex;
  final int? selectedAnswer;
  final bool isCompleted;
  final bool isExitedEarly;
  final int score;
  final int correctCount;
  final int skippedCount;
  final QuizMode mode;
  final int? categoryId;
  final int quizStartTimeMs;
  final int elapsedBeforePauseMs;
  final int? pauseStartMs;
  final int simulationLimitSeconds;
  final Level? previousLevel;
  final List<String> newlyUnlockedAchievements;

  const QuizSessionState({
    this.quizResult,
    this.questions = const [],
    this.currentIndex = 0,
    this.selectedAnswer,
    this.isCompleted = false,
    this.isExitedEarly = false,
    this.score = 0,
    this.correctCount = 0,
    this.skippedCount = 0,
    this.mode = QuizMode.category,
    this.categoryId,
    this.quizStartTimeMs = 0,
    this.elapsedBeforePauseMs = 0,
    this.pauseStartMs,
    this.simulationLimitSeconds = 0,
    this.previousLevel,
    this.newlyUnlockedAchievements = const [],
  });

  QuizSessionState copyWith({
    QuizResult? quizResult,
    List<Question>? questions,
    int? currentIndex,
    int? selectedAnswer,
    bool clearSelectedAnswer = false,
    bool? isCompleted,
    bool? isExitedEarly,
    int? score,
    int? correctCount,
    int? skippedCount,
    QuizMode? mode,
    int? categoryId,
    bool clearCategoryId = false,
    int? quizStartTimeMs,
    int? elapsedBeforePauseMs,
    int? pauseStartMs,
    bool clearPauseStartMs = false,
    int? simulationLimitSeconds,
    Level? previousLevel,
    List<String>? newlyUnlockedAchievements,
  }) {
    return QuizSessionState(
      quizResult: quizResult ?? this.quizResult,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      selectedAnswer:
          clearSelectedAnswer ? null : (selectedAnswer ?? this.selectedAnswer),
      isCompleted: isCompleted ?? this.isCompleted,
      isExitedEarly: isExitedEarly ?? this.isExitedEarly,
      score: score ?? this.score,
      correctCount: correctCount ?? this.correctCount,
      skippedCount: skippedCount ?? this.skippedCount,
      mode: mode ?? this.mode,
      categoryId:
          clearCategoryId ? null : (categoryId ?? this.categoryId),
      quizStartTimeMs: quizStartTimeMs ?? this.quizStartTimeMs,
      elapsedBeforePauseMs: elapsedBeforePauseMs ?? this.elapsedBeforePauseMs,
      pauseStartMs:
          clearPauseStartMs ? null : (pauseStartMs ?? this.pauseStartMs),
      simulationLimitSeconds:
          simulationLimitSeconds ?? this.simulationLimitSeconds,
      previousLevel: previousLevel ?? this.previousLevel,
      newlyUnlockedAchievements:
          newlyUnlockedAchievements ?? this.newlyUnlockedAchievements,
    );
  }
}

class QuizSession extends ChangeNotifier {
  final QuizRepository quizRepo;
  final ProgressRepository progressRepo;
  final AchievementChecker achievementChecker;

  QuizSession({
    required this.quizRepo,
    required this.progressRepo,
    required this.achievementChecker,
  });

  QuizSessionState _state = const QuizSessionState();
  QuizSessionState get state => _state;
  final List<QuestionAnswer> _userAnswers = [];
  int? _inProgressQuizId;

  List<Question> get questions => _state.questions;
  Question get currentQuestion => _state.questions[_state.currentIndex];
  int get currentIndex => _state.currentIndex;
  int? get selectedAnswer => _state.selectedAnswer;
  bool get isCompleted => _state.isCompleted;
  bool get isExitedEarly => _state.isExitedEarly;
  int get score => _state.score;
  int get correctCount => _state.correctCount;
  int get skippedCount => _state.skippedCount;
  QuizMode get mode => _state.mode;
  int? get categoryId => _state.categoryId;
  int get totalQuestions => _state.questions.length;
  bool get isSimulation => _state.mode == QuizMode.simulation;
  int get simulationLimitSeconds => _state.simulationLimitSeconds;
  QuizResult? get quizResult => _state.quizResult;
  Level? get previousLevel => _state.previousLevel;
  List<String> get newlyUnlockedAchievements => _state.newlyUnlockedAchievements;
  List<QuestionAnswer> get userAnswers => _userAnswers;

  int get elapsedSeconds {
    if (_state.quizStartTimeMs == 0) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final paused =
        _state.pauseStartMs != null ? now - _state.pauseStartMs! : 0;
    return ((now -
                _state.quizStartTimeMs -
                _state.elapsedBeforePauseMs -
                paused) /
            1000)
        .floor()
        .clamp(0, 999999);
  }

  int get remainingSeconds {
    if (!isSimulation) return 0;
    return (_state.simulationLimitSeconds - elapsedSeconds).clamp(0, 999999);
  }

  bool get isTimeUp =>
      isSimulation && elapsedSeconds >= _state.simulationLimitSeconds;

  Future<void> startCategoryQuiz({
    required List<Question> questions,
    required int categoryId,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final result = await quizRepo.createQuizResult(
      mode: QuizMode.category,
      categoryId: categoryId,
      totalQuestions: questions.length,
    );

    _state = QuizSessionState(
      quizResult: result,
      questions: questions,
      currentIndex: 0,
      mode: QuizMode.category,
      categoryId: categoryId,
      quizStartTimeMs: now,
      simulationLimitSeconds: 0,
    );
    _userAnswers.clear();
    _inProgressQuizId = null;

    await _saveProgress();
    notifyListeners();
  }

  Future<void> startSimulationQuiz({
    required List<Question> questions,
    int limitSeconds = 1800,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final result = await quizRepo.createQuizResult(
      mode: QuizMode.simulation,
      totalQuestions: questions.length,
    );

    _state = QuizSessionState(
      quizResult: result,
      questions: questions,
      currentIndex: 0,
      mode: QuizMode.simulation,
      quizStartTimeMs: now,
      simulationLimitSeconds: limitSeconds,
    );
    _userAnswers.clear();
    _inProgressQuizId = null;

    await _saveProgress();
    notifyListeners();
  }

  void selectAnswer(int answerIndex) {
    if (_state.isCompleted || _state.isExitedEarly) return;
    _state = _state.copyWith(selectedAnswer: answerIndex);
    notifyListeners();
  }

  Future<void> submitAnswer() async {
    if (_state.selectedAnswer == null ||
        _state.isCompleted ||
        _state.isExitedEarly) {
      return;
    }

    final question = currentQuestion;
    final isCorrect = _state.selectedAnswer == question.correctAnswer;
    final newScore =
        isCorrect ? _state.score + 10 : (_state.score - 5).clamp(0, 999999);

    final answer = QuestionAnswer(
      quizResultId: _state.quizResult!.id!,
      questionId: question.id,
      selectedAnswer: _state.selectedAnswer,
      isCorrect: isCorrect,
      isSkipped: false,
    );
    _userAnswers.add(answer);

    await quizRepo.saveAnswer(answer);

    await progressRepo.upsertQuestionStat(
      questionId: question.id,
      isCorrect: isCorrect,
      isSkipped: false,
    );
    await progressRepo.updateCorrectStreak(isCorrect);

    _state = _state.copyWith(
      score: newScore,
      correctCount: isCorrect ? _state.correctCount + 1 : _state.correctCount,
      currentIndex: _state.currentIndex + 1,
      clearSelectedAnswer: true,
    );
    await _saveProgress();
    notifyListeners();
  }

  Future<void> skipQuestion() async {
    if (_state.isCompleted || _state.isExitedEarly) return;

    final question = currentQuestion;
    final newSkipped = _state.skippedCount + 1;

    final answer = QuestionAnswer(
      quizResultId: _state.quizResult!.id!,
      questionId: question.id,
      isSkipped: true,
    );
    _userAnswers.add(answer);

    await quizRepo.saveAnswer(answer);

    await progressRepo.upsertQuestionStat(
      questionId: question.id,
      isCorrect: false,
      isSkipped: true,
    );
    await progressRepo.updateCorrectStreak(false);

    _state = _state.copyWith(
      skippedCount: newSkipped,
      currentIndex: _state.currentIndex + 1,
      clearSelectedAnswer: true,
    );
    await _saveProgress();
    notifyListeners();
  }

  Future<QuizResult?> completeQuiz() async {
    if (_state.isCompleted) return _state.quizResult;

    final timeTaken = elapsedSeconds;
    final updatedResult = _state.quizResult!.copyWith(
      score: _state.score,
      timeTakenSeconds: timeTaken,
      skippedCount: _state.skippedCount,
    );

    await quizRepo.updateQuizResult(updatedResult);
    await quizRepo.deleteInProgressQuiz();
    _inProgressQuizId = null;

    final progressBefore = await progressRepo.getUserProgress();
    final levelBefore = progressBefore.level;

    await progressRepo.awardPoints(_state.score);

    final today =
        DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final totalAnswered = _state.questions.length - _state.skippedCount;
    await progressRepo.upsertDailyStats(
      date: today,
      answered: totalAnswered,
      correct: _state.correctCount,
      skipped: _state.skippedCount,
      incrementQuizzes: true,
    );
    await progressRepo.updateDailyStreak(today);

    final updatedProgress = await progressRepo.getUserProgress();
    final newlyUnlocked = await achievementChecker.checkNewAchievements(
      quizResult: updatedResult,
      progress: updatedProgress,
    );

    _state = _state.copyWith(
      isCompleted: true,
      quizResult: updatedResult,
      previousLevel: levelBefore,
      newlyUnlockedAchievements: newlyUnlocked,
    );
    notifyListeners();
    return updatedResult;
  }

  Future<void> exitEarly() async {
    if (_state.isCompleted || _state.isExitedEarly) return;

    for (final answer in _userAnswers) {
      await progressRepo.rollbackQuestionStat(
        questionId: answer.questionId,
        isCorrect: answer.isCorrect ?? false,
        isSkipped: answer.isSkipped,
      );
    }

    if (_state.quizResult?.id != null) {
      await quizRepo.deleteQuizAndAnswers(_state.quizResult!.id!);
    }
    await quizRepo.deleteInProgressQuiz();
    _inProgressQuizId = null;

    _state = _state.copyWith(isExitedEarly: true);
    notifyListeners();
  }

  void onPause() {
    if (_state.pauseStartMs == null &&
        !_state.isCompleted &&
        !_state.isExitedEarly) {
      _state =
          _state.copyWith(pauseStartMs: DateTime.now().millisecondsSinceEpoch);
      unawaited(_saveProgress());
      notifyListeners();
    }
  }

  Future<void> onResume() async {
    if (_state.pauseStartMs != null) {
      final pauseDuration =
          DateTime.now().millisecondsSinceEpoch - _state.pauseStartMs!;
      _state = _state.copyWith(
        elapsedBeforePauseMs: _state.elapsedBeforePauseMs + pauseDuration,
        clearPauseStartMs: true,
      );

      if (isSimulation && isTimeUp) {
        await completeQuiz();
        return;
      }

      await _saveProgress();
      notifyListeners();
    }
  }

  Future<void> restoreFromInProgress({
    required InProgressQuiz inProgress,
    required QuizResult quizResult,
    required List<Question> questions,
    required int correctCount,
    Level? previousLevel,
  }) async {
    _state = QuizSessionState(
      quizResult: quizResult,
      questions: questions,
      currentIndex: inProgress.currentQuestionIndex,
      quizStartTimeMs: inProgress.quizStartTimeMs,
      elapsedBeforePauseMs: inProgress.elapsedTimeBeforePauseMs,
      pauseStartMs: inProgress.pauseStartMs,
      mode: quizResult.mode,
      categoryId: quizResult.categoryId,
      score: quizResult.score,
      correctCount: correctCount,
      skippedCount: quizResult.skippedCount,
      simulationLimitSeconds:
          quizResult.mode == QuizMode.simulation ? 1800 : 0,
      previousLevel: previousLevel,
    );

    if (quizResult.id != null) {
      final existingAnswers = await quizRepo.getAnswersForQuiz(quizResult.id!);
      _userAnswers
        ..clear()
        ..addAll(existingAnswers);
    }

    if (isSimulation && isTimeUp) {
      await completeQuiz();
    } else {
      notifyListeners();
    }
  }

  Future<void> _saveProgress() async {
    if (_state.quizResult?.id == null) return;
    final inProgress = InProgressQuiz(
      id: _inProgressQuizId,
      quizResultId: _state.quizResult!.id!,
      currentQuestionIndex: _state.currentIndex,
      quizStartTimeMs: _state.quizStartTimeMs,
      elapsedTimeBeforePauseMs: _state.elapsedBeforePauseMs,
      isPaused: _state.pauseStartMs != null,
      pauseStartMs: _state.pauseStartMs,
      lastUpdatedMs: DateTime.now().millisecondsSinceEpoch,
    );
    final saved = await quizRepo.saveInProgressQuiz(inProgress);
    _inProgressQuizId = saved.id;
  }
}
