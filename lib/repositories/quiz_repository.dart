import 'package:sqflite/sqflite.dart';

import 'package:ccse_prep/models/in_progress_quiz.dart';
import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';

class QuizRepository {
  final Database _db;

  QuizRepository(this._db);

  Future<QuizResult> createQuizResult({
    required QuizMode mode,
    int? categoryId,
    required int totalQuestions,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await _db.insert('QuizResult', {
      'date': now,
      'mode': mode.name,
      'categoryId': categoryId,
      'score': 0,
      'totalQuestions': totalQuestions,
      'timeTakenSeconds': 0,
      'skippedCount': 0,
    });
    return QuizResult(
      id: id,
      date: now,
      mode: mode,
      categoryId: categoryId,
      totalQuestions: totalQuestions,
    );
  }

  Future<void> saveAnswer(QuestionAnswer answer) async {
    await _db.insert('QuestionAnswer', answer.toMap());
  }

  Future<void> updateQuizResult(QuizResult result) async {
    await _db.update(
      'QuizResult',
      result.toMap(),
      where: 'id = ?',
      whereArgs: [result.id],
    );
  }

  Future<QuizResult?> getQuizResult(int id) async {
    final maps = await _db.query(
      'QuizResult',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return QuizResult.fromMap(maps.first);
  }

  Future<List<QuestionAnswer>> getAnswersForQuiz(int quizResultId) async {
    final maps = await _db.query(
      'QuestionAnswer',
      where: 'quizResultId = ?',
      whereArgs: [quizResultId],
      orderBy: 'id',
    );
    return maps.map((m) => QuestionAnswer.fromMap(m)).toList();
  }

  Future<InProgressQuiz> saveInProgressQuiz(InProgressQuiz quiz) async {
    if (quiz.id != null) {
      await _db.update(
        'InProgressQuiz',
        quiz.toMap(),
        where: 'id = ?',
        whereArgs: [quiz.id],
      );
      return quiz;
    } else {
      final id = await _db.insert('InProgressQuiz', quiz.toMap());
      return quiz.copyWith(id: id);
    }
  }

  Future<InProgressQuiz?> getInProgressQuiz() async {
    final maps = await _db.query(
      'InProgressQuiz',
      orderBy: 'lastUpdatedMs DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return InProgressQuiz.fromMap(maps.first);
  }

  Future<void> deleteInProgressQuiz() async {
    await _db.delete('InProgressQuiz');
  }

  Future<void> deleteQuizAndAnswers(int quizResultId) async {
    await _db.delete(
      'QuestionAnswer',
      where: 'quizResultId = ?',
      whereArgs: [quizResultId],
    );
    await _db.delete(
      'InProgressQuiz',
      where: 'quizResultId = ?',
      whereArgs: [quizResultId],
    );
    await _db.delete('QuizResult', where: 'id = ?', whereArgs: [quizResultId]);
  }

  Future<List<QuizResult>> getQuizHistory({int limit = 20, int offset = 0}) async {
    final maps = await _db.query(
      'QuizResult',
      where: 'timeTakenSeconds > 0',
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((m) => QuizResult.fromMap(m)).toList();
  }

  Future<List<Question>> getQuestionsForSimulation({
    required Map<int, int> categoryDistribution,
    required QuestionFetcher fetcher,
  }) async {
    final allQuestions = <Question>[];
    for (final entry in categoryDistribution.entries) {
      final questions = await fetcher(
        entry.key,
        limit: entry.value,
      );
      allQuestions.addAll(questions);
    }
    allQuestions.shuffle();
    return allQuestions;
  }
}

typedef QuestionFetcher = Future<List<Question>> Function(
  int categoryId, {
  int? limit,
});
