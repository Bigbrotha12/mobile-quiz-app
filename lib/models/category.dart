class Category {
  final int id;
  final String name;
  final String shortName;
  final String description;
  final int questionCount;

  const Category({
    required this.id,
    required this.name,
    required this.shortName,
    required this.description,
    required this.questionCount,
  });

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      shortName: map['shortName'] as String,
      description: map['description'] as String,
      questionCount: map['questionCount'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'shortName': shortName,
      'description': description,
      'questionCount': questionCount,
    };
  }
}
