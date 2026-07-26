import 'dart:convert';

class Question {
  final int id;
  final int categoryId;
  final String questionText;
  final List<String> options;
  final int correctAnswer;

  const Question({
    required this.id,
    required this.categoryId,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
  });

  factory Question.fromMap(Map<String, Object?> map) {
    return Question(
      id: map['id'] as int,
      categoryId: map['categoryId'] as int,
      questionText: map['questionText'] as String,
      options: (jsonDecode(map['options'] as String) as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      correctAnswer: map['correctAnswer'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'categoryId': categoryId,
      'questionText': questionText,
      'options': jsonEncode(options),
      'correctAnswer': correctAnswer,
    };
  }
}
