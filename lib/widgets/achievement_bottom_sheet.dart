import 'package:flutter/material.dart';

import 'package:ccse_prep/models/achievement_definitions.dart';
import 'package:ccse_prep/theme/app_colors.dart';

class AchievementBottomSheet extends StatefulWidget {
  final List<String> achievementTypes;

  const AchievementBottomSheet({
    super.key,
    required this.achievementTypes,
  });

  static Future<void> show(BuildContext context, List<String> achievementTypes) {
    if (achievementTypes.isEmpty) return Future.value();
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => AchievementBottomSheet(achievementTypes: achievementTypes),
    );
  }

  @override
  State<AchievementBottomSheet> createState() => _AchievementBottomSheetState();
}

class _AchievementBottomSheetState extends State<AchievementBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value * 200),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              widget.achievementTypes.length == 1 ? '¡Nuevo logro!' : '¡Nuevos logros!',
              style: theme.textTheme.displaySmall?.copyWith(
                color: AppColors.achievementGold,
              ),
            ),
            const SizedBox(height: 24),
            ...widget.achievementTypes.map((type) {
              final info = getAchievementInfo(type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _AchievementUnlockTile(info: info),
              );
            }),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('¡Genial!'),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }
}

class _AchievementUnlockTile extends StatelessWidget {
  final AchievementInfo info;

  const _AchievementUnlockTile({required this.info});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Logro desbloqueado: ${info.displayName}. ${info.description}',
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.achievementGold.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              info.icon,
              color: AppColors.achievementGold,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.displayName,
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  info.description,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
