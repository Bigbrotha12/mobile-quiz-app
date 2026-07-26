import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/theme/app_colors.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progressRepo = ref.read(progressRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _SectionHeader(title: 'Datos de estudio'),
          ListTile(
            leading: const Icon(Icons.refresh_outlined, color: AppColors.warning),
            title: const Text('Reiniciar estadísticas'),
            subtitle: const Text(
              'Reinicia el historial de quizzes y estadísticas de preguntas. Tus puntos y logros se conservan.',
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
            onTap: () => _confirmResetStats(context, progressRepo, ref),
          ),
          const Divider(height: 1, indent: 72),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.error),
            title: const Text('Reiniciar todo el progreso'),
            subtitle: const Text(
              'Elimina todo el progreso, incluyendo puntos, logros e historial.',
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
            onTap: () => _confirmResetAll(context, ref),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              'Versión 1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetStats(
    BuildContext context,
    dynamic progressRepo,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Reiniciar estadísticas?'),
        content: const Text(
          'Se reiniciarán todas las estadísticas de preguntas y el historial de quizzes. Tus puntos y logros se conservarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await progressRepo.resetQuestionStats();
        ref.invalidate(quizRepositoryProvider);
        ref.invalidate(progressRepositoryProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Estadísticas reiniciadas')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al reiniciar estadísticas')),
          );
        }
      }
    }
  }

  Future<void> _confirmResetAll(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Reiniciar todo el progreso?'),
        content: const Text(
          'Esto eliminará todo tu progreso: puntos, logros, historial de quizzes y estadísticas. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reiniciar todo'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(progressRepositoryProvider).resetAllProgress();
        ref.invalidate(quizRepositoryProvider);
        ref.invalidate(progressRepositoryProvider);
        ref.invalidate(achievementCheckerProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Progreso reiniciado')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al reiniciar progreso')),
          );
        }
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
