class QuestionStat {
  final int? id;
  final int questionId;
  final int timesAnswered;
  final int timesCorrect;
  final int timesSkipped;
  final DateTime? lastInteracted;

  const QuestionStat({
    this.id,
    required this.questionId,
    this.timesAnswered = 0,
    this.timesCorrect = 0,
    this.timesSkipped = 0,
    this.lastInteracted,
  });

  QuestionStat copyWith({
    int? id,
    int? questionId,
    int? timesAnswered,
    int? timesCorrect,
    int? timesSkipped,
    DateTime? lastInteracted,
  }) {
    return QuestionStat(
      id: id ?? this.id,
      questionId: questionId ?? this.questionId,
      timesAnswered: timesAnswered ?? this.timesAnswered,
      timesCorrect: timesCorrect ?? this.timesCorrect,
      timesSkipped: timesSkipped ?? this.timesSkipped,
      lastInteracted: lastInteracted ?? this.lastInteracted,
    );
  }

  factory QuestionStat.fromMap(Map<String, Object?> map) {
    return QuestionStat(
      id: map['id'] as int?,
      questionId: map['questionId'] as int,
      timesAnswered: map['timesAnswered'] as int,
      timesCorrect: map['timesCorrect'] as int,
      timesSkipped: map['timesSkipped'] as int,
      lastInteracted: map['lastInteracted'] != null
          ? DateTime.parse(map['lastInteracted'] as String)
          : null,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'questionId': questionId,
      'timesAnswered': timesAnswered,
      'timesCorrect': timesCorrect,
      'timesSkipped': timesSkipped,
      'lastInteracted': lastInteracted?.toIso8601String(),
    };
  }
}
