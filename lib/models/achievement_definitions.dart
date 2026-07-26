import 'package:flutter/material.dart';

class AchievementType {
  static const String firstSteps = 'first_steps';
  static const String perfectScore = 'perfect_score';
  static const String categoryMaster = 'category_master';
  static const String weekWarrior = 'week_warrior';
  static const String centuryClub = 'century_club';
  static const String examReady = 'exam_ready';
}

class AchievementInfo {
  final String type;
  final String displayName;
  final String description;
  final IconData icon;

  const AchievementInfo({
    required this.type,
    required this.displayName,
    required this.description,
    required this.icon,
  });
}

const kAllAchievements = [
  AchievementInfo(
    type: AchievementType.firstSteps,
    displayName: 'Primeros Pasos',
    description: 'Completa tu primer quiz',
    icon: Icons.flag_outlined,
  ),
  AchievementInfo(
    type: AchievementType.perfectScore,
    displayName: 'Puntuación Perfecta',
    description: 'Obtén 100% en un quiz (mínimo 10 preguntas)',
    icon: Icons.star_outline,
  ),
  AchievementInfo(
    type: AchievementType.categoryMaster,
    displayName: 'Maestro de Categoría',
    description: 'Responde todas las preguntas de una categoría correctamente',
    icon: Icons.school_outlined,
  ),
  AchievementInfo(
    type: AchievementType.weekWarrior,
    displayName: 'Guerrero de la Semana',
    description: 'Racha de estudio de 7 días',
    icon: Icons.local_fire_department_outlined,
  ),
  AchievementInfo(
    type: AchievementType.centuryClub,
    displayName: 'Club del Siglo',
    description: 'Completa 100 preguntas en total',
    icon: Icons.emoji_events_outlined,
  ),
  AchievementInfo(
    type: AchievementType.examReady,
    displayName: 'Listo para el Examen',
    description: 'Completa 10 simulacros con 80%+ de precisión',
    icon: Icons.workspace_premium_outlined,
  ),
];

AchievementInfo getAchievementInfo(String type) {
  return kAllAchievements.firstWhere(
    (a) => a.type == type,
    orElse: () => AchievementInfo(
      type: type,
      displayName: type,
      description: '',
      icon: Icons.help_outline,
    ),
  );
}
