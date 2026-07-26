import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/providers/quiz_session.dart';
import 'package:ccse_prep/theme/app_colors.dart';

class QuizScreen extends ConsumerStatefulWidget {
  final String mode;
  final int? categoryId;
  final int questionCount;

  const QuizScreen({
    super.key,
    required this.mode,
    this.categoryId,
    this.questionCount = 10,
  });

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  bool _loading = true;
  String? _error;
  bool _didListen = false;

  bool get _isSimulation => widget.mode == 'simulation';

  @override
  void initState() {
    super.initState();
    _initQuiz();
  }

  Future<void> _initQuiz() async {
    try {
      final questionRepo = ref.read(questionRepositoryProvider);
      final quizRepo = ref.read(quizRepositoryProvider);
      final session = ref.read(quizSessionProvider);

      List<Question> questions;

      if (_isSimulation) {
        const distribution = {1: 10, 2: 3, 3: 2, 4: 3, 5: 7};
        questions = await quizRepo.getQuestionsForSimulation(
          categoryDistribution: distribution,
          fetcher: questionRepo.getRandomQuestionsByCategory,
        );
        await session.startSimulationQuiz(questions: questions);
      } else {
        final catId = widget.categoryId;
        if (catId == null) {
          setState(() {
            _error = 'Categoría no válida';
            _loading = false;
          });
          return;
        }

        final count = widget.questionCount;
        final actualCount = count == 0 ? null : count;
        questions = await questionRepo.getRandomQuestionsByCategory(
          catId,
          limit: actualCount,
        );

        if (questions.isEmpty) {
          setState(() {
            _error = 'No hay preguntas disponibles';
            _loading = false;
          });
          return;
        }

        if (actualCount != null && questions.length < actualCount) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Solo hay ${questions.length} preguntas disponibles',
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }

        await session.startCategoryQuiz(questions: questions, categoryId: catId);
      }

      setState(() => _loading = false);
    } catch (e) {
      setState(() {
        _error = 'Error al cargar preguntas';
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _exitQuiz() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Salir del quiz?'),
        content: const Text('Tu progreso se perderá.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final session = ref.read(quizSessionProvider);
      try {
        await session.exitEarly();
        if (mounted) context.go('/');
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al salir del quiz')),
          );
          if (mounted) context.go('/');
        }
      }
    }
  }

  Future<void> _submitAnswer() async {
    final session = ref.read(quizSessionProvider);
    try {
      await session.submitAnswer();

      if (mounted && session.currentIndex >= session.totalQuestions) {
        await session.completeQuiz();
        if (mounted) context.go('/quiz-results');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar respuesta')),
        );
      }
    }
  }

  Future<void> _skipQuestion() async {
    final session = ref.read(quizSessionProvider);
    try {
      await session.skipQuestion();

      if (mounted && session.currentIndex >= session.totalQuestions) {
        await session.completeQuiz();
        if (mounted) context.go('/quiz-results');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al omitir pregunta')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<QuizSession>(quizSessionProvider, (prev, next) {
      if (next.isCompleted && !(prev?.isCompleted ?? false) && !_didListen) {
        _didListen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/quiz-results');
        });
      }
      if (_isSimulation && !next.isCompleted && !next.isExitedEarly) {
        if (next.isTimeUp) {
          unawaited(next.completeQuiz().catchError((_) => null));
        }
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _exitQuiz();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isSimulation ? 'Simulacro' : 'Práctica'),
          leading: Semantics(
            label: 'Salir del quiz',
            child: IconButton(
              icon: const Icon(Icons.close),
              onPressed: _exitQuiz,
              tooltip: 'Salir',
            ),
          ),
          actions: [
            if (_isSimulation) ...[
              const SizedBox(width: 8),
              _TimerDisplay(session: ref.watch(quizSessionProvider)),
              const SizedBox(width: 16),
            ],
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 16),
            Text(_error!, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('Volver'),
            ),
          ],
        ),
      );
    }

    final session = ref.watch(quizSessionProvider);
    if (session.currentIndex >= session.totalQuestions) {
      return const Center(child: CircularProgressIndicator());
    }

    final question = session.currentQuestion;
    final selected = session.selectedAnswer;
    final width = MediaQuery.of(context).size.width;
    final maxWidth = width >= 840 ? 700.0 : (width >= 480 ? 600.0 : double.infinity);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProgressHeader(
                  current: session.currentIndex + 1,
                  total: session.totalQuestions,
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          label: 'Pregunta ${session.currentIndex + 1} de ${session.totalQuestions}',
                          child: Text(
                            question.questionText,
                            style: Theme.of(context).textTheme.displaySmall,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ...List.generate(question.options.length, (i) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OptionTile(
                              index: i,
                              text: question.options[i],
                              isSelected: selected == i,
                              onTap: () => session.selectAnswer(i),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Semantics(
                      label: 'Omitir pregunta',
                      child: OutlinedButton(
                        onPressed: _skipQuestion,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text('Omitir'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        label: session.currentIndex == session.totalQuestions - 1
                            ? 'Finalizar quiz'
                            : 'Siguiente pregunta',
                        child: ElevatedButton(
                          onPressed: selected == null ? null : _submitAnswer,
                          child: Text(
                            session.currentIndex == session.totalQuestions - 1
                                ? 'Finalizar'
                                : 'Siguiente',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final int current;
  final int total;

  const _ProgressHeader({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = current / total;
    return Semantics(
      label: 'Pregunta $current de $total, ${(progress * 100).round()} por ciento completado',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pregunta $current de $total',
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                '${(progress * 100).round()}%',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto Mono',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final int index;
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.index,
    required this.text,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final letter = String.fromCharCode(65 + index);

    return Semantics(
      label: 'Opción $letter: $text${isSelected ? ", seleccionada" : ""}',
      selected: isSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.border.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: Center(
                        child: Text(
                          letter,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      text,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerDisplay extends StatefulWidget {
  final QuizSession session;
  const _TimerDisplay({required this.session});

  @override
  State<_TimerDisplay> createState() => _TimerDisplayState();
}

class _TimerDisplayState extends State<_TimerDisplay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.session.remainingSeconds;
    final mins = remaining ~/ 60;
    final secs = remaining % 60;
    final isLow = remaining < 300;

    return Semantics(
      label: 'Tiempo restante: $mins minutos y $secs segundos',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isLow
              ? AppColors.error.withValues(alpha: 0.1)
              : AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 16,
              color: isLow ? AppColors.error : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: isLow ? AppColors.error : AppColors.primary,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
