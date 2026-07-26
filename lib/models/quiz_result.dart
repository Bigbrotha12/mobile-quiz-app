import 'package:ccse_prep/models/quiz_mode.dart';

class QuizResult {
  final int? id;
  final String date;
  final QuizMode mode;
  final int? categoryId;
  final int score;
  final int totalQuestions;
  final int timeTakenSeconds;
  final int skippedCount;

  const QuizResult({
    this.id,
    required this.date,
    required this.mode,
    this.categoryId,
    this.score = 0,
    this.totalQuestions = 0,
    this.timeTakenSeconds = 0,
    this.skippedCount = 0,
  });

  QuizResult copyWith({
    int? id,
    String? date,
    QuizMode? mode,
    int? categoryId,
    int? score,
    int? totalQuestions,
    int? timeTakenSeconds,
    int? skippedCount,
  }) {
    return QuizResult(
      id: id ?? this.id,
      date: date ?? this.date,
      mode: mode ?? this.mode,
      categoryId: categoryId ?? this.categoryId,
      score: score ?? this.score,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      timeTakenSeconds: timeTakenSeconds ?? this.timeTakenSeconds,
      skippedCount: skippedCount ?? this.skippedCount,
    );
  }

  factory QuizResult.fromMap(Map<String, Object?> map) {
    return QuizResult(
      id: map['id'] as int?,
      date: map['date'] as String,
      mode: QuizMode.values.firstWhere(
        (m) => m.name == map['mode'],
        orElse: () => QuizMode.category,
      ),
      categoryId: map['categoryId'] as int?,
      score: map['score'] as int,
      totalQuestions: map['totalQuestions'] as int,
      timeTakenSeconds: map['timeTakenSeconds'] as int,
      skippedCount: map['skippedCount'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'mode': mode.name,
      'categoryId': categoryId,
      'score': score,
      'totalQuestions': totalQuestions,
      'timeTakenSeconds': timeTakenSeconds,
      'skippedCount': skippedCount,
    };
  }
}
