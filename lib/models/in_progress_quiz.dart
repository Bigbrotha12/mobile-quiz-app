class InProgressQuiz {
  final int? id;
  final int quizResultId;
  final int currentQuestionIndex;
  final int quizStartTimeMs;
  final int elapsedTimeBeforePauseMs;
  final bool isPaused;
  final int? pauseStartMs;
  final int lastUpdatedMs;

  const InProgressQuiz({
    this.id,
    required this.quizResultId,
    required this.currentQuestionIndex,
    required this.quizStartTimeMs,
    required this.elapsedTimeBeforePauseMs,
    this.isPaused = false,
    this.pauseStartMs,
    required this.lastUpdatedMs,
  });

  InProgressQuiz copyWith({
    int? id,
    int? quizResultId,
    int? currentQuestionIndex,
    int? quizStartTimeMs,
    int? elapsedTimeBeforePauseMs,
    bool? isPaused,
    int? pauseStartMs,
    bool clearPauseStartMs = false,
    int? lastUpdatedMs,
  }) {
    return InProgressQuiz(
      id: id ?? this.id,
      quizResultId: quizResultId ?? this.quizResultId,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      quizStartTimeMs: quizStartTimeMs ?? this.quizStartTimeMs,
      elapsedTimeBeforePauseMs:
          elapsedTimeBeforePauseMs ?? this.elapsedTimeBeforePauseMs,
      isPaused: isPaused ?? this.isPaused,
      pauseStartMs:
          clearPauseStartMs ? null : (pauseStartMs ?? this.pauseStartMs),
      lastUpdatedMs: lastUpdatedMs ?? this.lastUpdatedMs,
    );
  }

  factory InProgressQuiz.fromMap(Map<String, Object?> map) {
    return InProgressQuiz(
      id: map['id'] as int?,
      quizResultId: map['quizResultId'] as int,
      currentQuestionIndex: map['currentQuestionIndex'] as int,
      quizStartTimeMs: map['quizStartTimeMs'] as int,
      elapsedTimeBeforePauseMs: map['elapsedTimeBeforePauseMs'] as int,
      isPaused: (map['isPaused'] as int?) == 1,
      pauseStartMs: map['pauseStartMs'] as int?,
      lastUpdatedMs: map['lastUpdatedMs'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'quizResultId': quizResultId,
      'currentQuestionIndex': currentQuestionIndex,
      'quizStartTimeMs': quizStartTimeMs,
      'elapsedTimeBeforePauseMs': elapsedTimeBeforePauseMs,
      'isPaused': isPaused ? 1 : 0,
      'pauseStartMs': pauseStartMs,
      'lastUpdatedMs': lastUpdatedMs,
    };
  }
}
