import 'package:sqflite/sqflite.dart';

import 'package:ccse_prep/models/category.dart';
import 'package:ccse_prep/models/question.dart';

class QuestionRepository {
  final Database _db;

  QuestionRepository(this._db);

  Future<List<Category>> getAllCategories() async {
    final maps = await _db.query('Category', orderBy: 'id');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<Category?> getCategoryById(int id) async {
    final maps = await _db.query('Category', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  Future<List<Question>> getQuestionsByCategory(int categoryId) async {
    final maps = await _db.query(
      'Question',
      where: 'categoryId = ?',
      whereArgs: [categoryId],
      orderBy: 'id',
    );
    return maps.map((m) => Question.fromMap(m)).toList();
  }

  Future<List<Question>> getRandomQuestionsByCategory(
    int categoryId, {
    int? limit,
  }) async {
    final maps = await _db.query(
      'Question',
      where: 'categoryId = ?',
      whereArgs: [categoryId],
      orderBy: 'RANDOM()',
      limit: limit,
    );
    return maps.map((m) => Question.fromMap(m)).toList();
  }

  Future<Question?> getQuestionById(int id) async {
    final maps = await _db.query(
      'Question',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Question.fromMap(maps.first);
  }

  Future<List<Question>> getQuestionsByIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final placeholders = ids.map((_) => '?').join(',');
    final maps = await _db.query(
      'Question',
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
    return maps.map((m) => Question.fromMap(m)).toList();
  }

  Future<int> getCategoryQuestionCount(int categoryId) async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as count FROM Question WHERE categoryId = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
