import 'package:ccse_prep/models/level.dart';

class UserProgress {
  final int id;
  final int totalPoints;
  final Level level;
  final int correctStreak;
  final int dailyStreakDays;
  final String? lastQuizDateUtc;
  final int questionsVersion;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProgress({
    this.id = 1,
    this.totalPoints = 0,
    this.level = Level.bronze,
    this.correctStreak = 0,
    this.dailyStreakDays = 0,
    this.lastQuizDateUtc,
    this.questionsVersion = 1,
    required this.createdAt,
    required this.updatedAt,
  });

  UserProgress copyWith({
    int? id,
    int? totalPoints,
    Level? level,
    int? correctStreak,
    int? dailyStreakDays,
    String? lastQuizDateUtc,
    int? questionsVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProgress(
      id: id ?? this.id,
      totalPoints: totalPoints ?? this.totalPoints,
      level: level ?? this.level,
      correctStreak: correctStreak ?? this.correctStreak,
      dailyStreakDays: dailyStreakDays ?? this.dailyStreakDays,
      lastQuizDateUtc: lastQuizDateUtc ?? this.lastQuizDateUtc,
      questionsVersion: questionsVersion ?? this.questionsVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserProgress.fromMap(Map<String, Object?> map) {
    return UserProgress(
      id: map['id'] as int,
      totalPoints: map['totalPoints'] as int,
      level: Level.fromString(map['level'] as String),
      correctStreak: map['correctStreak'] as int,
      dailyStreakDays: map['dailyStreakDays'] as int,
      lastQuizDateUtc: map['lastQuizDateUtc'] as String?,
      questionsVersion: map['questionsVersion'] as int,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'totalPoints': totalPoints,
      'level': level.name,
      'correctStreak': correctStreak,
      'dailyStreakDays': dailyStreakDays,
      'lastQuizDateUtc': lastQuizDateUtc,
      'questionsVersion': questionsVersion,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
