import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ccse_prep/models/level.dart';
import 'package:ccse_prep/models/user_progress.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';
import 'package:ccse_prep/widgets/shimmer.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late Future<_ProgressData> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadProgress();
  }

  void _refreshProgress() {
    setState(() {
      _dashboardFuture = _loadProgress();
    });
  }

  Future<_ProgressData> _loadProgress() async {
    try {
      final dbState = ref.read(databaseProvider);
      if (dbState.isLoading) {
        await ref.read(databaseProvider.future);
      }
      
      final progressRepo = ref.read(progressRepositoryProvider);
      final progress = await progressRepo.getUserProgress();
      final accuracy = await progressRepo.getOverallAccuracy();
      final quizRepo = ref.read(quizRepositoryProvider);
      final quizHistory = await quizRepo.getQuizHistory(limit: 1);
      return _ProgressData(
        progress: progress,
        accuracy: accuracy,
        hasHistory: quizHistory.isNotEmpty,
      );
    } catch (e) {
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(progressRepositoryProvider, (_, next) {
      _refreshProgress();
    });
    ref.listen(quizRepositoryProvider, (_, next) {
      _refreshProgress();
    });

    final theme = Theme.of(context);
    final width = MediaQuery.of(context).size.width;
    final useTwoColumns = width >= 480;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CCSE Prep'),
        actions: [
          Semantics(
            label: 'Ver logros',
            child: IconButton(
              icon: const Icon(Icons.emoji_events_outlined),
              onPressed: () => context.push('/achievements'),
              tooltip: 'Logros',
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Modos de práctica', style: theme.textTheme.displaySmall),
            const SizedBox(height: 16),
            if (useTwoColumns)
              Row(
                children: [
                  Expanded(
                    child: _QuizModeCard(
                      icon: Icons.category_outlined,
                      title: 'Práctica por categoría',
                      subtitle: 'Elige una categoría y practica a tu ritmo',
                      onTap: () => context.push('/category-select'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuizModeCard(
                      icon: Icons.timer_outlined,
                      title: 'Simulacro completo',
                      subtitle: '25 preguntas, 30 minutos',
                      onTap: () => context.go('/quiz?mode=simulation'),
                    ),
                  ),
                ],
              )
            else ...[
              _QuizModeCard(
                icon: Icons.category_outlined,
                title: 'Práctica por categoría',
                subtitle: 'Elige una categoría y practica a tu ritmo',
                onTap: () => context.push('/category-select'),
              ),
              const SizedBox(height: 12),
              _QuizModeCard(
                icon: Icons.timer_outlined,
                title: 'Simulacro completo',
                subtitle: '25 preguntas, 30 minutos',
                onTap: () => context.go('/quiz?mode=simulation'),
              ),
            ],
            const SizedBox(height: 32),
            Text('Tu progreso', style: theme.textTheme.displaySmall),
            const SizedBox(height: 16),
            FutureBuilder<_ProgressData>(
              future: _dashboardFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Shimmer(
                    child: Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.border.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return _ProgressError(
                    onRetry: _refreshProgress,
                  );
                }
                final data = snapshot.data!;
                if (!data.hasHistory) {
                  return const _EmptyProgress();
                }
                return _ProgressSummary(data: data);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressData {
  final UserProgress progress;
  final double accuracy;
  final bool hasHistory;

  const _ProgressData({
    required this.progress,
    required this.accuracy,
    required this.hasHistory,
  });
}

class _QuizModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuizModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$title. $subtitle',
      button: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.displaySmall),
                      const SizedBox(height: 4),
                      Text(subtitle, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  final _ProgressData data;
  const _ProgressSummary({required this.data});

  @override
  Widget build(BuildContext context) {
    final progress = data.progress;
    final accuracyPct = (data.accuracy * 100).round();

    Color accuracyColor;
    if (accuracyPct >= 80) {
      accuracyColor = AppColors.success;
    } else if (accuracyPct >= 50) {
      accuracyColor = AppColors.warning;
    } else {
      accuracyColor = AppColors.error;
    }

    return Semantics(
      label: 'Nivel ${progress.level.displayName}, ${progress.totalPoints} puntos. Precisión $accuracyPct por ciento. Racha de ${progress.dailyStreakDays} días.',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                icon: _levelIcon(progress.level),
                label: progress.level.displayName,
                value: '${progress.totalPoints} pts',
                color: AppColors.primary,
              ),
            ),
            Container(
              width: 1,
              height: 48,
              color: AppColors.border,
            ),
            Expanded(
              child: _StatColumn(
                icon: Icons.check_circle_outline,
                label: 'Precisión',
                value: '$accuracyPct%',
                color: accuracyColor,
              ),
            ),
            Container(
              width: 1,
              height: 48,
              color: AppColors.border,
            ),
            Expanded(
              child: _StatColumn(
                icon: Icons.local_fire_department_outlined,
                label: 'Racha',
                value: '${progress.dailyStreakDays} días',
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _levelIcon(Level level) => switch (level) {
    Level.bronze => Icons.shield_outlined,
    Level.silver => Icons.star_outline,
    Level.gold => Icons.emoji_events_outlined,
    Level.platinum => Icons.workspace_premium_outlined,
  };
}

class _StatColumn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatColumn({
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
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.displaySmall?.copyWith(
            color: color,
            fontFamily: 'Roboto Mono',
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _EmptyProgress extends StatelessWidget {
  const _EmptyProgress();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Haz tu primer quiz para ver tu progreso',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.book_outlined,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'Haz tu primer quiz para ver tu progreso',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressError extends StatelessWidget {
  final VoidCallback onRetry;
  const _ProgressError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Error al cargar el progreso',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
