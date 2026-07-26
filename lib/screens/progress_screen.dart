import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ccse_prep/models/daily_stats.dart';
import 'package:ccse_prep/models/quiz_mode.dart';
import 'package:ccse_prep/models/quiz_result.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';
import 'package:ccse_prep/widgets/shimmer.dart';

const _months = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

const _dayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

String _formatDate(String isoDate) {
  final dt = DateTime.parse(isoDate).toLocal();
  return '${dt.day} ${_months[dt.month - 1]}';
}

String _formatTime(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  List<QuizResult> _quizHistory = [];
  bool _loadingMore = false;
  bool _hasMore = true;
  Future<_DashboardData>? _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _loadInitialHistory();
  }

  Future<void> _loadInitialHistory() async {
    try {
      final dbState = ref.read(databaseProvider);
      if (dbState.isLoading) {
        await ref.read(databaseProvider.future);
      }
      
      final history = await ref.read(quizRepositoryProvider).getQuizHistory(
        limit: 20,
        offset: 0,
      );
      if (!mounted) return;
      setState(() {
        _quizHistory = history;
        _hasMore = history.length >= 20;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _quizHistory = [];
        _hasMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final more = await ref.read(quizRepositoryProvider).getQuizHistory(
      limit: 20,
      offset: _quizHistory.length,
    );
    if (!mounted) return;
    setState(() {
      _quizHistory.addAll(more);
      _hasMore = more.length >= 20;
      _loadingMore = false;
    });
  }

  Future<void> _refreshDashboard() async {
    final progressRepo = ref.read(progressRepositoryProvider);
    setState(() {
      _quizHistory = [];
      _hasMore = true;
      _dashboardFuture = _loadDashboard(progressRepo);
    });
    await _loadInitialHistory();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(progressRepositoryProvider, (_, next) {
      _refreshDashboard();
    });
    ref.listen(quizRepositoryProvider, (_, next) {
      _loadInitialHistory();
    });

    final theme = Theme.of(context);
    final dbState = ref.watch(databaseProvider);
    
    if (dbState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    if (dbState.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Progreso')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              const Text('Error al cargar la base de datos'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() {}),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    
    final progressRepo = ref.watch(progressRepositoryProvider);
    _dashboardFuture ??= _loadDashboard(progressRepo);

    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _DashboardSkeleton();
          }
          if (snapshot.hasError) {
            return _DashboardError(onRetry: () => _refreshDashboard());
          }
          final data = snapshot.data ?? _DashboardData.empty;
          if (!data.hasData) {
            return _EmptyDashboard();
          }
          return _buildContent(context, theme, data);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, ThemeData theme, _DashboardData data) {
    final width = MediaQuery.of(context).size.width;
    final useTwoColumns = width >= 480;

    return RefreshIndicator(
      onRefresh: _refreshDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (useTwoColumns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        if (data.weakCategories.isNotEmpty) ...[
                          _WeakAreasCard(
                            weakCategories: data.weakCategories,
                            categoryNames: data.categoryNames,
                            onPractice: (catId) => context.push(
                              '/category-select',
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                        _OverallAccuracyCard(
                          accuracy: data.overallAccuracy,
                          totalAnswered: data.totalAnswered,
                          streak: data.streak,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _ChartCard(dailyStats: data.dailyStats),
                  ),
                ],
              )
            else ...[
              if (data.weakCategories.isNotEmpty) ...[
                _WeakAreasCard(
                  weakCategories: data.weakCategories,
                  categoryNames: data.categoryNames,
                  onPractice: (catId) => context.push('/category-select'),
                ),
                const SizedBox(height: 24),
              ],
              _OverallAccuracyCard(
                accuracy: data.overallAccuracy,
                totalAnswered: data.totalAnswered,
                streak: data.streak,
              ),
              const SizedBox(height: 24),
              _ChartCard(dailyStats: data.dailyStats),
            ],
            const SizedBox(height: 24),
            _QuizHistorySection(
              history: _quizHistory,
              hasMore: _hasMore,
              loadingMore: _loadingMore,
              onLoadMore: _loadMore,
            ),
          ],
        ),
      ),
    );
  }

  Future<_DashboardData> _loadDashboard(dynamic progressRepo) async {
    final accuracyByCat = await progressRepo.getAccuracyByCategory() as Map<int, double>;
    final overallAccuracy = await progressRepo.getOverallAccuracy() as double;
    final dailyStats = await progressRepo.getDailyStats(days: 7) as List<DailyStats>;
    final progress = await progressRepo.getUserProgress();
    final categoryNames = await progressRepo.getCategoryNames() as Map<int, String>;

    final weakCats = <int, double>{};
    accuracyByCat.forEach((catId, acc) {
      if (acc < 0.6) weakCats[catId] = acc;
    });

    final sortedWeak = Map.fromEntries(
      weakCats.entries.toList()..sort((a, b) => a.value.compareTo(b.value)),
    );

    int categoriesWithData = 0;
    for (final acc in accuracyByCat.values) {
      if (acc > 0) categoriesWithData++;
    }

    return _DashboardData(
      weakCategories: sortedWeak,
      overallAccuracy: overallAccuracy,
      dailyStats: dailyStats,
      categoryNames: categoryNames,
      totalAnswered: categoriesWithData,
      streak: progress.dailyStreakDays,
      hasData: accuracyByCat.isNotEmpty || dailyStats.isNotEmpty,
    );
  }
}

class _DashboardData {
  final Map<int, double> weakCategories;
  final double overallAccuracy;
  final List<DailyStats> dailyStats;
  final Map<int, String> categoryNames;
  final int totalAnswered;
  final int streak;
  final bool hasData;

  const _DashboardData({
    required this.weakCategories,
    required this.overallAccuracy,
    required this.dailyStats,
    required this.categoryNames,
    required this.totalAnswered,
    required this.streak,
    required this.hasData,
  });

  static const empty = _DashboardData(
    weakCategories: {},
    overallAccuracy: 0,
    dailyStats: [],
    categoryNames: {},
    totalAnswered: 0,
    streak: 0,
    hasData: false,
  );
}

class _WeakAreasCard extends StatelessWidget {
  final Map<int, double> weakCategories;
  final Map<int, String> categoryNames;
  final ValueChanged<int> onPractice;

  const _WeakAreasCard({
    required this.weakCategories,
    required this.categoryNames,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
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
              const Icon(Icons.warning_amber_outlined, color: AppColors.error, size: 20),
              const SizedBox(width: 8),
              Text('Áreas débiles', style: theme.textTheme.displaySmall),
            ],
          ),
          const SizedBox(height: 16),
          ...weakCategories.entries.map((entry) {
            final pct = (entry.value * 100).round();
            final name = categoryNames[entry.key] ?? 'Categoría ${entry.key}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                label: '$name, $pct por ciento de precisión',
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        name,
                        style: theme.textTheme.bodyLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$pct%',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.error,
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 32,
                      child: TextButton(
                        onPressed: () => onPractice(entry.key),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Practicar'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OverallAccuracyCard extends StatelessWidget {
  final double accuracy;
  final int totalAnswered;
  final int streak;

  const _OverallAccuracyCard({
    required this.accuracy,
    required this.totalAnswered,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (accuracy * 100).round();

    Color accuracyColor;
    if (pct >= 80) {
      accuracyColor = AppColors.success;
    } else if (pct >= 50) {
      accuracyColor = AppColors.warning;
    } else {
      accuracyColor = AppColors.error;
    }

    return Semantics(
      label: 'Precisión general: $pct por ciento. Racha: $streak días.',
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
              child: Column(
                children: [
                  Text(
                    '$pct%',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: accuracyColor,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Precisión', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Container(width: 1, height: 40, color: AppColors.border),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$streak',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: AppColors.secondary,
                      fontFamily: 'Roboto Mono',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 14,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 2),
                      Text('Racha', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final List<DailyStats> dailyStats;

  const _ChartCard({required this.dailyStats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last7 = _fillLast7Days(dailyStats);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Últimos 7 días', style: theme.textTheme.displaySmall),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: last7.every((d) => d.totalAnswered == 0)
                ? Center(
                    child: Text(
                      'Sin datos',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 100,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) {
                              if (value == 0 || value == 50 || value == 100) {
                                return Text(
                                  '${value.toInt()}%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx >= 0 && idx < last7.length) {
                                final dt = DateTime.parse(last7[idx].date);
                                final dayIdx = dt.weekday - 1;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _dayLabels[dayIdx],
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 10,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 50,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: AppColors.border.withValues(alpha: 0.5),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(last7.length, (i) {
                        final stat = last7[i];
                        final acc = stat.totalAnswered > 0
                            ? (stat.totalCorrect / stat.totalAnswered * 100)
                            : 0.0;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: acc,
                              width: 16,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              color: acc >= 80
                                  ? AppColors.success
                                  : acc >= 50
                                      ? AppColors.warning
                                      : acc > 0
                                          ? AppColors.error
                                          : AppColors.border,
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  List<DailyStats> _fillLast7Days(List<DailyStats> stats) {
    final now = DateTime.now().toUtc();
    final statMap = {for (final s in stats) s.date: s};
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      return statMap[dateStr] ??
          DailyStats(date: dateStr);
    });
  }
}

class _QuizHistorySection extends StatelessWidget {
  final List<QuizResult> history;
  final bool hasMore;
  final bool loadingMore;
  final VoidCallback onLoadMore;

  const _QuizHistorySection({
    required this.history,
    required this.hasMore,
    required this.loadingMore,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (history.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Historial', style: theme.textTheme.displaySmall),
        const SizedBox(height: 16),
        ...history.map((r) => _QuizHistoryTile(result: r)),
        if (hasMore) ...[
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: loadingMore ? null : onLoadMore,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(160, 40),
              ),
              child: loadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Cargar más'),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuizHistoryTile extends StatelessWidget {
  final QuizResult result;
  const _QuizHistoryTile({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final answered = result.totalQuestions - result.skippedCount;
    final correctFromScore = (result.score / 10).round().clamp(0, answered);
    final accuracy = answered > 0
        ? (correctFromScore / answered * 100).round()
        : 0;
    final modeLabel = result.mode == QuizMode.simulation ? 'Simulacro' : 'Práctica';

    return Semantics(
      label: '$modeLabel, ${_formatDate(result.date)}, $accuracy por ciento de precisión',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(modeLabel, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(result.date),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${result.score} pts',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFamily: 'Roboto Mono',
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (result.mode == QuizMode.simulation) ...[
                      Text(
                        _formatTime(result.timeTakenSeconds),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Text(
                      '$accuracy%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'Roboto Mono',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Semantics(
        label: 'Haz tu primer quiz para ver tu progreso',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bar_chart_outlined,
              size: 64,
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

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Shimmer(child: _SkeletonBlock(height: 120)),
          const SizedBox(height: 24),
          Shimmer(child: _SkeletonBlock(height: 80)),
          const SizedBox(height: 24),
          Shimmer(child: _SkeletonBlock(height: 200)),
          const SizedBox(height: 24),
          Shimmer(child: _SkeletonBlock(height: 24)),
          const SizedBox(height: 12),
          Shimmer(child: _SkeletonBlock(height: 60)),
          const SizedBox(height: 12),
          Shimmer(child: _SkeletonBlock(height: 60)),
        ],
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double height;
  const _SkeletonBlock({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  final VoidCallback onRetry;
  const _DashboardError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 16),
          Text(
            'Error al cargar el progreso',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
