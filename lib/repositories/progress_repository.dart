import 'package:sqflite/sqflite.dart';

import 'package:ccse_prep/models/achievement.dart';
import 'package:ccse_prep/models/daily_stats.dart';
import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/question_stat.dart';
import 'package:ccse_prep/models/user_progress.dart';

class ProgressRepository {
  final Database _db;

  ProgressRepository(this._db);

  Future<UserProgress> getUserProgress() async {
    final maps = await _db.query('UserProgress', where: 'id = 1', limit: 1);
    if (maps.isEmpty) {
      return await _createDefaultProgress();
    }
    return UserProgress.fromMap(maps.first);
  }

  Future<UserProgress> updateUserProgress(UserProgress progress) async {
    final updated = progress.copyWith(updatedAt: DateTime.now().toUtc());
    await _db.update(
      'UserProgress',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
    return updated;
  }

  Future<void> awardPoints(int points) async {
    final progress = await getUserProgress();
    final newPoints = (progress.totalPoints + points).clamp(0, 999999);
    final newLevel = Level.fromPoints(newPoints);
    await updateUserProgress(
      progress.copyWith(totalPoints: newPoints, level: newLevel),
    );
  }

  Future<void> updateCorrectStreak(bool isCorrect) async {
    final progress = await getUserProgress();
    await updateUserProgress(
      progress.copyWith(correctStreak: isCorrect ? progress.correctStreak + 1 : 0),
    );
  }

  Future<void> updateDailyStreak(String todayUtc) async {
    final progress = await getUserProgress();
    final lastDate = progress.lastQuizDateUtc;

    if (lastDate == todayUtc) return;

    int newStreak;
    if (lastDate == null) {
      newStreak = 1;
    } else {
      final last = DateTime.parse(lastDate);
      final today = DateTime.parse(todayUtc);
      final diff = today.difference(last).inDays;
      if (diff == 1) {
        newStreak = progress.dailyStreakDays + 1;
      } else if (diff > 1) {
        newStreak = 1;
      } else {
        newStreak = progress.dailyStreakDays;
      }
    }

    await updateUserProgress(
      progress.copyWith(dailyStreakDays: newStreak, lastQuizDateUtc: todayUtc),
    );
  }

  Future<QuestionStat> getQuestionStat(int questionId) async {
    final maps = await _db.query(
      'QuestionStat',
      where: 'questionId = ?',
      whereArgs: [questionId],
      limit: 1,
    );
    if (maps.isEmpty) {
      return QuestionStat(questionId: questionId);
    }
    return QuestionStat.fromMap(maps.first);
  }

  Future<void> upsertQuestionStat({
    required int questionId,
    required bool isCorrect,
    required bool isSkipped,
  }) async {
    final stat = await getQuestionStat(questionId);
    final now = DateTime.now().toUtc().toIso8601String();

    final updated = stat.copyWith(
      timesAnswered: stat.timesAnswered + (isSkipped ? 0 : 1),
      timesCorrect: stat.timesCorrect + (isCorrect ? 1 : 0),
      timesSkipped: stat.timesSkipped + (isSkipped ? 1 : 0),
      lastInteracted: DateTime.parse(now),
    );

    if (stat.id != null) {
      await _db.update(
        'QuestionStat',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [stat.id],
      );
    } else {
      await _db.insert('QuestionStat', updated.toMap());
    }
  }

  Future<void> rollbackQuestionStat({
    required int questionId,
    required bool isCorrect,
    required bool isSkipped,
  }) async {
    final stat = await getQuestionStat(questionId);
    if (stat.id == null) return;

    final timesAnswered = (stat.timesAnswered - (isSkipped ? 0 : 1)).clamp(0, 999999);
    final timesCorrect = (stat.timesCorrect - (isCorrect ? 1 : 0)).clamp(0, 999999);
    final timesSkipped = (stat.timesSkipped - (isSkipped ? 1 : 0)).clamp(0, 999999);

    if (timesAnswered == 0 && timesSkipped == 0) {
      await _db.delete('QuestionStat', where: 'id = ?', whereArgs: [stat.id]);
    } else {
      await _db.update(
        'QuestionStat',
        stat.copyWith(
          timesAnswered: timesAnswered,
          timesCorrect: timesCorrect,
          timesSkipped: timesSkipped,
        ).toMap(),
        where: 'id = ?',
        whereArgs: [stat.id],
      );
    }
  }

  Future<List<QuestionStat>> getAllQuestionStats() async {
    final maps = await _db.query('QuestionStat');
    return maps.map((m) => QuestionStat.fromMap(m)).toList();
  }

  Future<Map<int, double>> getAccuracyByCategory() async {
    final result = await _db.rawQuery('''
      SELECT q.categoryId,
             SUM(qs.timesAnswered) as totalAnswered,
             SUM(qs.timesCorrect) as totalCorrect
      FROM QuestionStat qs
      JOIN Question q ON qs.questionId = q.id
      GROUP BY q.categoryId
      HAVING SUM(qs.timesAnswered) > 0
    ''');

    final map = <int, double>{};
    for (final row in result) {
      final catId = row['categoryId'] as int;
      final answered = (row['totalAnswered'] as num?)?.toDouble() ?? 0;
      final correct = (row['totalCorrect'] as num?)?.toDouble() ?? 0;
      map[catId] = answered > 0 ? correct / answered : 0.0;
    }
    return map;
  }

  Future<void> upsertDailyStats({
    required String date,
    required int answered,
    required int correct,
    required int skipped,
    bool incrementQuizzes = false,
  }) async {
    final existing = await _db.query(
      'DailyStats',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );

    if (existing.isEmpty) {
      await _db.insert('DailyStats', {
        'date': date,
        'totalAnswered': answered,
        'totalCorrect': correct,
        'totalSkipped': skipped,
        'quizzesCompleted': incrementQuizzes ? 1 : 0,
      });
    } else {
      final row = DailyStats.fromMap(existing.first);
      await _db.update(
        'DailyStats',
        row
            .copyWith(
              totalAnswered: row.totalAnswered + answered,
              totalCorrect: row.totalCorrect + correct,
              totalSkipped: row.totalSkipped + skipped,
              quizzesCompleted:
                  row.quizzesCompleted + (incrementQuizzes ? 1 : 0),
            )
            .toMap(),
        where: 'id = ?',
        whereArgs: [row.id],
      );
    }
  }

  Future<List<DailyStats>> getDailyStats({int days = 7}) async {
    final cutoff =
        DateTime.now().toUtc().subtract(Duration(days: days)).toIso8601String().substring(0, 10);
    final maps = await _db.query(
      'DailyStats',
      where: 'date >= ?',
      whereArgs: [cutoff],
      orderBy: 'date ASC',
    );
    return maps.map((m) => DailyStats.fromMap(m)).toList();
  }

  Future<List<QuestionStat>> getWeakQuestions({int minMisses = 2}) async {
    final maps = await _db.query(
      'QuestionStat',
      where: '(timesAnswered - timesCorrect) >= ?',
      whereArgs: [minMisses],
      orderBy: '(timesAnswered - timesCorrect) DESC',
    );
    return maps.map((m) => QuestionStat.fromMap(m)).toList();
  }

  Future<void> saveAchievement(String achievementType) async {
    final existing = await _db.query(
      'Achievement',
      where: 'userId = 1 AND achievementType = ?',
      whereArgs: [achievementType],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    await _db.insert('Achievement', {
      'userId': 1,
      'achievementType': achievementType,
      'unlockedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<Achievement>> getAllAchievements() async {
    final maps = await _db.query('Achievement', orderBy: 'unlockedAt DESC');
    return maps.map((m) => Achievement.fromMap(m)).toList();
  }

  Future<bool> hasAchievement(String achievementType) async {
    final count = Sqflite.firstIntValue(
      await _db.rawQuery(
        'SELECT COUNT(*) FROM Achievement WHERE userId = 1 AND achievementType = ?',
        [achievementType],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<double> getOverallAccuracy() async {
    final result = await _db.rawQuery(
      'SELECT SUM(timesAnswered) as answered, SUM(timesCorrect) as correct FROM QuestionStat',
    );
    final answered = (result.first['answered'] as num?)?.toDouble() ?? 0;
    final correct = (result.first['correct'] as num?)?.toDouble() ?? 0;
    return answered > 0 ? correct / answered : 0.0;
  }

  Future<Map<int, String>> getCategoryNames() async {
    final maps = await _db.query('Category', columns: ['id', 'name']);
    return {for (final m in maps) m['id'] as int: m['name'] as String};
  }

  Future<List<Map<String, dynamic>>> getWeakQuestionsWithText({
    int minMisses = 2,
  }) async {
    final maps = await _db.rawQuery('''
      SELECT qs.questionId, qs.timesAnswered, qs.timesCorrect, qs.timesSkipped,
             q.questionText, q.categoryId
      FROM QuestionStat qs
      JOIN Question q ON qs.questionId = q.id
      WHERE (qs.timesAnswered - qs.timesCorrect) >= ?
      ORDER BY (qs.timesAnswered - qs.timesCorrect) DESC
    ''', [minMisses]);
    return maps;
  }

  Future<void> resetQuestionStats() async {
    await _db.transaction((txn) async {
      await txn.update('QuestionStat', {
        'timesAnswered': 0,
        'timesCorrect': 0,
        'timesSkipped': 0,
        'lastInteracted': null,
      });
      await txn.update('DailyStats', {
        'totalAnswered': 0,
        'totalCorrect': 0,
        'totalSkipped': 0,
        'quizzesCompleted': 0,
      });
      await txn.delete('QuestionAnswer');
      await txn.delete('QuizResult');
    });
  }

  Future<void> resetAllProgress() async {
    await _db.transaction((txn) async {
      await txn.update('QuestionStat', {
        'timesAnswered': 0,
        'timesCorrect': 0,
        'timesSkipped': 0,
        'lastInteracted': null,
      });
      await txn.update('DailyStats', {
        'totalAnswered': 0,
        'totalCorrect': 0,
        'totalSkipped': 0,
        'quizzesCompleted': 0,
      });
      await txn.delete('QuestionAnswer');
      await txn.delete('QuizResult');
      final now = DateTime.now().toUtc().toIso8601String();
      await txn.update('UserProgress', {
        'totalPoints': 0,
        'level': Level.bronze.name,
        'correctStreak': 0,
        'dailyStreakDays': 0,
        'lastQuizDateUtc': null,
        'updatedAt': now,
      });
      await txn.delete('Achievement');
    });
  }

  Future<UserProgress> _createDefaultProgress() async {
    final now = DateTime.now().toUtc().toIso8601String();
    final progress = UserProgress(
      totalPoints: 0,
      level: Level.bronze,
      correctStreak: 0,
      dailyStreakDays: 0,
      questionsVersion: 1,
      createdAt: DateTime.parse(now),
      updatedAt: DateTime.parse(now),
    );
    await _db.insert('UserProgress', progress.toMap());
    return progress;
  }
}
