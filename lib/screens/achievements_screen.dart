import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ccse_prep/models/achievement.dart';
import 'package:ccse_prep/models/achievement_definitions.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';

const _months = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String _formatDate(DateTime date) {
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progressRepo = ref.watch(progressRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Logros')),
      body: FutureBuilder<List<Achievement>>(
        future: progressRepo.getAllAchievements(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text(
                    'Error al cargar logros',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => (context as Element).markNeedsBuild(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final unlocked = snapshot.data ?? [];
          final unlockedTypes = unlocked.map((a) => a.achievementType).toSet();

          if (unlocked.isEmpty) {
            return _EmptyAchievements();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: kAllAchievements.length,
            itemBuilder: (context, index) {
              final info = kAllAchievements[index];
              final isUnlocked = unlockedTypes.contains(info.type);
              final achievement = unlocked.where((a) => a.achievementType == info.type).firstOrNull;
              return _AchievementTile(
                info: info,
                isUnlocked: isUnlocked,
                unlockedAt: achievement?.unlockedAt,
              );
            },
          );
        },
      ),
    );
  }
}

class _EmptyAchievements extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: 48),
        const Icon(
          Icons.emoji_events_outlined,
          size: 64,
          color: AppColors.textMuted,
        ),
        const SizedBox(height: 16),
        Text(
          'Completa quizzes para desbloquear logros',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: kAllAchievements.length,
            itemBuilder: (context, index) {
              final info = kAllAchievements[index];
              return _AchievementTile(
                info: info,
                isUnlocked: false,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final AchievementInfo info;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  const _AchievementTile({
    required this.info,
    required this.isUnlocked,
    this.unlockedAt,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = isUnlocked ? AppColors.achievementGold : AppColors.textMuted;
    final textColor = isUnlocked ? AppColors.textPrimary : AppColors.textMuted;

    return Semantics(
      label: '${info.displayName}. ${info.description}.${isUnlocked ? " Desbloqueado." : " Bloqueado."}',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: isUnlocked ? AppColors.achievementGold.withValues(alpha: 0.05) : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isUnlocked ? AppColors.achievementGold.withValues(alpha: 0.3) : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isUnlocked ? info.icon : Icons.lock_outline,
                color: iconColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.displayName,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: textColor,
                      fontWeight: isUnlocked ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    info.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: textColor,
                    ),
                  ),
                  if (unlockedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Desbloqueado el ${_formatDate(unlockedAt!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isUnlocked)
              const Icon(
                Icons.check_circle,
                color: AppColors.achievementGold,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
