enum Level {
  bronze(0, 499, 'Bronce'),
  silver(500, 1499, 'Plata'),
  gold(1500, 2999, 'Oro'),
  platinum(3000, 999999, 'Platino');

  final int minPoints;
  final int maxPoints;
  final String displayName;

  const Level(this.minPoints, this.maxPoints, this.displayName);

  static Level fromPoints(int points) {
    for (final level in values) {
      if (points >= level.minPoints && points <= level.maxPoints) {
        return level;
      }
    }
    return bronze;
  }

  static Level fromString(String value) {
    return Level.values.firstWhere(
      (l) => l.name == value,
      orElse: () => Level.bronze,
    );
  }
}
