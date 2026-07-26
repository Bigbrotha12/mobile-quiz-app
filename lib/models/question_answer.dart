class QuestionAnswer {
  final int? id;
  final int quizResultId;
  final int questionId;
  final int? selectedAnswer;
  final bool? isCorrect;
  final bool isSkipped;

  const QuestionAnswer({
    this.id,
    required this.quizResultId,
    required this.questionId,
    this.selectedAnswer,
    this.isCorrect,
    this.isSkipped = false,
  });

  factory QuestionAnswer.fromMap(Map<String, Object?> map) {
    final isCorrectRaw = map['isCorrect'];
    return QuestionAnswer(
      id: map['id'] as int?,
      quizResultId: map['quizResultId'] as int,
      questionId: map['questionId'] as int,
      selectedAnswer: map['selectedAnswer'] as int?,
      isCorrect:
          isCorrectRaw == null ? null : (isCorrectRaw as int) == 1,
      isSkipped: (map['isSkipped'] as int) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'quizResultId': quizResultId,
      'questionId': questionId,
      'selectedAnswer': selectedAnswer,
      'isCorrect': isCorrect == null ? null : (isCorrect! ? 1 : 0),
      'isSkipped': isSkipped ? 1 : 0,
    };
  }
}
