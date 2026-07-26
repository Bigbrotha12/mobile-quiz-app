class Achievement {
  final int? id;
  final int userId;
  final String achievementType;
  final DateTime unlockedAt;

  const Achievement({
    this.id,
    this.userId = 1,
    required this.achievementType,
    required this.unlockedAt,
  });

  factory Achievement.fromMap(Map<String, Object?> map) {
    return Achievement(
      id: map['id'] as int?,
      userId: map['userId'] as int,
      achievementType: map['achievementType'] as String,
      unlockedAt: DateTime.parse(map['unlockedAt'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'achievementType': achievementType,
      'unlockedAt': unlockedAt.toIso8601String(),
    };
  }
}
