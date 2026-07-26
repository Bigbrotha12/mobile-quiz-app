class DailyStats {
  final int? id;
  final String date;
  final int totalAnswered;
  final int totalCorrect;
  final int totalSkipped;
  final int quizzesCompleted;

  const DailyStats({
    this.id,
    required this.date,
    this.totalAnswered = 0,
    this.totalCorrect = 0,
    this.totalSkipped = 0,
    this.quizzesCompleted = 0,
  });

  DailyStats copyWith({
    int? id,
    String? date,
    int? totalAnswered,
    int? totalCorrect,
    int? totalSkipped,
    int? quizzesCompleted,
  }) {
    return DailyStats(
      id: id ?? this.id,
      date: date ?? this.date,
      totalAnswered: totalAnswered ?? this.totalAnswered,
      totalCorrect: totalCorrect ?? this.totalCorrect,
      totalSkipped: totalSkipped ?? this.totalSkipped,
      quizzesCompleted: quizzesCompleted ?? this.quizzesCompleted,
    );
  }

  factory DailyStats.fromMap(Map<String, Object?> map) {
    return DailyStats(
      id: map['id'] as int?,
      date: map['date'] as String,
      totalAnswered: map['totalAnswered'] as int,
      totalCorrect: map['totalCorrect'] as int,
      totalSkipped: map['totalSkipped'] as int,
      quizzesCompleted: map['quizzesCompleted'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'totalAnswered': totalAnswered,
      'totalCorrect': totalCorrect,
      'totalSkipped': totalSkipped,
      'quizzesCompleted': quizzesCompleted,
    };
  }
}
