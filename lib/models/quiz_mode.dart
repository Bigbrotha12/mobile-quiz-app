enum QuizMode {
  category,
  simulation;

  String get label => switch (this) {
    QuizMode.category => 'Práctica por categoría',
    QuizMode.simulation => 'Simulacro completo',
  };
}
