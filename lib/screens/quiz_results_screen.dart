import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';
import 'package:ccse_prep/widgets/achievement_bottom_sheet.dart';

class QuizResultsScreen extends ConsumerStatefulWidget {
  const QuizResultsScreen({super.key});

  @override
  ConsumerState<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends ConsumerState<QuizResultsScreen>
    with SingleTickerProviderStateMixin {
  bool _dialogsShown = false;
  late AnimationController _levelUpController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _levelUpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _levelUpController, curve: Curves.easeOutCubic),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDialogsIfNeeded();
    });
  }

  @override
  void dispose() {
    _levelUpController.dispose();
    super.dispose();
  }

  void _showDialogsIfNeeded() {
    if (_dialogsShown) return;
    final session = ref.read(quizSessionProvider);
    if (!session.isCompleted) return;
    _dialogsShown = true;
    _showLevelUpAndAchievements();
  }

  Future<void> _showLevelUpAndAchievements() async {
    final session = ref.read(quizSessionProvider);
    final currentProgress = await ref.read(progressRepositoryProvider).getUserProgress();
    final currentLevel = currentProgress.level;
    final previousLevel = session.previousLevel;

    if (previousLevel != null && currentLevel != previousLevel) {
      if (!mounted) return;
      final didClose = await _showLevelUpDialog(currentLevel);
      if (didClose == true && !mounted) return;
    }

    if (!mounted) return;
    if (session.newlyUnlockedAchievements.isNotEmpty) {
      await AchievementBottomSheet.show(context, session.newlyUnlockedAchievements);
    }
  }

  Future<bool?> _showLevelUpDialog(Level newLevel) {
    _levelUpController.forward(from: 0.0);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        alignment: Alignment.center,
        title: const Text('¡Subiste de nivel!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _levelIcon(newLevel),
                  color: AppColors.secondary,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              newLevel.displayName,
              style: Theme.of(ctx).textTheme.displayMedium?.copyWith(
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('¡Genial!'),
          ),
        ],
      ),
    );
  }

  IconData _levelIcon(Level level) => switch (level) {
    Level.bronze => Icons.shield_outlined,
    Level.silver => Icons.star_outline,
    Level.gold => Icons.emoji_events_outlined,
    Level.platinum => Icons.workspace_premium_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(quizSessionProvider);
    final theme = Theme.of(context);

    final quizResult = session.quizResult;
    if (quizResult == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Resultados')),
        body: const Center(child: Text('No hay resultados')),
      );
    }

    final totalQuestions = session.totalQuestions;
    final correct = session.correctCount;
    final skipped = session.skippedCount;
    final answered = totalQuestions - skipped;
    final accuracy = answered > 0 ? (correct / answered * 100).round() : 0;
    final timeTaken = quizResult.timeTakenSeconds;
    final isSimulation = session.isSimulation;

    final mins = timeTaken ~/ 60;
    final secs = timeTaken % 60;
    final timeStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    Color accuracyColor;
    if (accuracy >= 80) {
      accuracyColor = AppColors.success;
    } else if (accuracy >= 50) {
      accuracyColor = AppColors.warning;
    } else {
      accuracyColor = AppColors.error;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Resultados')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 1),
              Semantics(
                label: 'Puntuación: ${quizResult.score} puntos. $accuracy por ciento de precisión.',
                child: Center(
                  child: Text(
                    '${quizResult.score}',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'puntos',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  '$accuracy% precisión',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: accuracyColor,
                    fontFamily: 'Roboto Mono',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSimulation) ...[
                    const Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeStr,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                  _ResultStat(
                    icon: Icons.check_circle_outline,
                    label: 'Correctas',
                    value: '$correct',
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 16),
                  _ResultStat(
                    icon: Icons.skip_next,
                    label: 'Omitidas',
                    value: '$skipped',
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 16),
                  _ResultStat(
                    icon: Icons.quiz_outlined,
                    label: 'Total',
                    value: '$totalQuestions',
                    color: AppColors.primary,
                  ),
                ],
              ),
              const Spacer(flex: 2),
              OutlinedButton.icon(
                onPressed: () => context.push('/quiz-review'),
                icon: const Icon(Icons.list_alt_outlined),
                label: const Text('Revisar respuestas'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.go('/'),
                child: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ResultStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: $value',
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontFamily: 'Roboto Mono',
            ),
          ),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
