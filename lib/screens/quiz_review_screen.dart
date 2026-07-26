import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ccse_prep/models/question.dart';
import 'package:ccse_prep/models/question_answer.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';

class QuizReviewScreen extends ConsumerWidget {
  const QuizReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(quizSessionProvider);
    final questions = session.questions;
    final answers = session.userAnswers;

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Revisar respuestas')),
        body: const Center(child: Text('No hay datos de revisión')),
      );
    }

    final correct = session.correctCount;
    final skipped = session.skippedCount;
    final total = questions.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Revisar respuestas')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Semantics(
              label: '$correct correctas de $total. $skipped omitidas.',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ReviewStat(
                    icon: Icons.check_circle_outline,
                    label: 'Correctas',
                    value: '$correct',
                    color: AppColors.success,
                  ),
                  _ReviewStat(
                    icon: Icons.cancel_outlined,
                    label: 'Incorrectas',
                    value: '${total - correct - skipped}',
                    color: AppColors.error,
                  ),
                  _ReviewStat(
                    icon: Icons.skip_next,
                    label: 'Omitidas',
                    value: '$skipped',
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: questions.length,
              itemBuilder: (context, index) {
                final question = questions[index];
                final answer = index < answers.length ? answers[index] : null;
                return _ReviewQuestionTile(
                  index: index + 1,
                  question: question,
                  answer: answer,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ReviewStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(color: color),
        ),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _ReviewQuestionTile extends StatelessWidget {
  final int index;
  final Question question;
  final QuestionAnswer? answer;

  const _ReviewQuestionTile({
    required this.index,
    required this.question,
    this.answer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSkipped = answer?.isSkipped ?? true;
    final isCorrect = answer?.isCorrect ?? false;

    Color statusColor;
    String statusLabel;
    if (isSkipped) {
      statusColor = AppColors.textMuted;
      statusLabel = 'Omitida';
    } else if (isCorrect) {
      statusColor = AppColors.success;
      statusLabel = 'Correcta';
    } else {
      statusColor = AppColors.error;
      statusLabel = 'Incorrecta';
    }

    return Semantics(
      label: 'Pregunta $index. $statusLabel.',
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$index',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    question.questionText,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(question.options.length, (i) {
              final isUserAnswer = answer?.selectedAnswer == i;
              final isCorrectAnswer = question.correctAnswer == i;
              return _ReviewOption(
                index: i,
                text: question.options[i],
                isUserAnswer: isUserAnswer,
                isCorrectAnswer: isCorrectAnswer,
                isSkipped: isSkipped,
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ReviewOption extends StatelessWidget {
  final int index;
  final String text;
  final bool isUserAnswer;
  final bool isCorrectAnswer;
  final bool isSkipped;

  const _ReviewOption({
    required this.index,
    required this.text,
    required this.isUserAnswer,
    required this.isCorrectAnswer,
    required this.isSkipped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final letter = String.fromCharCode(65 + index);

    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData? trailingIcon;
    Color? trailingColor;

    if (isCorrectAnswer) {
      bgColor = AppColors.success.withValues(alpha: 0.08);
      borderColor = AppColors.success;
      textColor = AppColors.success;
      trailingIcon = Icons.check;
      trailingColor = AppColors.success;
    } else if (isUserAnswer && !isSkipped) {
      bgColor = AppColors.error.withValues(alpha: 0.08);
      borderColor = AppColors.error;
      textColor = AppColors.error;
      trailingIcon = Icons.close;
      trailingColor = AppColors.error;
    } else {
      bgColor = AppColors.surface;
      borderColor = AppColors.border;
      textColor = AppColors.textPrimary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCorrectAnswer
                  ? AppColors.success
                  : (isUserAnswer && !isSkipped)
                      ? AppColors.error
                      : AppColors.border.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                letter,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: (isCorrectAnswer || (isUserAnswer && !isSkipped))
                      ? Colors.white
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: textColor,
                fontWeight: (isCorrectAnswer || isUserAnswer)
                    ? FontWeight.w500
                    : FontWeight.w400,
              ),
            ),
          ),
          if (trailingIcon != null)
            Icon(trailingIcon, size: 18, color: trailingColor),
        ],
      ),
    );
  }
}
