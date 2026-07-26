import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/repositories/question_repository.dart';

Future<Database> createTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: kDatabaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Category (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            shortName TEXT NOT NULL,
            description TEXT NOT NULL,
            questionCount INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE Question (
            id INTEGER PRIMARY KEY,
            categoryId INTEGER NOT NULL,
            questionText TEXT NOT NULL,
            options TEXT NOT NULL,
            correctAnswer INTEGER NOT NULL,
            FOREIGN KEY (categoryId) REFERENCES Category(id)
          )
        ''');
      },
    ),
  );
  return db;
}

Future<void> seedTestData(Database db) async {
  await db.insert('Category', {
    'id': 1,
    'name': 'Gobierno',
    'shortName': 'government',
    'description': 'Gobierno category',
    'questionCount': 3,
  });
  await db.insert('Category', {
    'id': 2,
    'name': 'Cultura',
    'shortName': 'culture',
    'description': 'Cultura category',
    'questionCount': 2,
  });

  await db.insert('Question', {
    'id': 1,
    'categoryId': 1,
    'questionText': 'Question 1',
    'options': jsonEncode(['A', 'B', 'C']),
    'correctAnswer': 0,
  });
  await db.insert('Question', {
    'id': 2,
    'categoryId': 1,
    'questionText': 'Question 2',
    'options': jsonEncode(['A', 'B']),
    'correctAnswer': 1,
  });
  await db.insert('Question', {
    'id': 3,
    'categoryId': 2,
    'questionText': 'Question 3',
    'options': jsonEncode(['True', 'False']),
    'correctAnswer': 0,
  });
}

void main() {
  group('QuestionRepository', () {
    late Database db;
    late QuestionRepository repo;

    setUp(() async {
      db = await createTestDatabase();
      await seedTestData(db);
      repo = QuestionRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    group('getAllCategories', () {
      test('returns all categories ordered by id', () async {
        final categories = await repo.getAllCategories();
        expect(categories.length, 2);
        expect(categories[0].name, 'Gobierno');
        expect(categories[1].name, 'Cultura');
      });
    });

    group('getCategoryById', () {
      test('returns category by id', () async {
        final cat = await repo.getCategoryById(1);
        expect(cat, isNotNull);
        expect(cat!.name, 'Gobierno');
      });

      test('returns null for non-existent category', () async {
        final cat = await repo.getCategoryById(999);
        expect(cat, isNull);
      });
    });

    group('getQuestionsByCategory', () {
      test('returns questions for category', () async {
        final questions = await repo.getQuestionsByCategory(1);
        expect(questions.length, 2);
        expect(questions[0].questionText, 'Question 1');
        expect(questions[1].questionText, 'Question 2');
      });

      test('returns empty list for category with no questions', () async {
        await db.insert('Category', {
          'id': 3,
          'name': 'Empty',
          'shortName': 'empty',
          'description': 'Empty category',
          'questionCount': 0,
        });
        final questions = await repo.getQuestionsByCategory(3);
        expect(questions, isEmpty);
      });
    });

    group('getRandomQuestionsByCategory', () {
      test('returns limited random questions', () async {
        final questions = await repo.getRandomQuestionsByCategory(1, limit: 1);
        expect(questions.length, 1);
        expect(questions.first.categoryId, 1);
      });

      test('returns all if limit not specified', () async {
        final questions = await repo.getRandomQuestionsByCategory(1);
        expect(questions.length, 2);
      });

      test('parses options as list of strings', () async {
        final questions = await repo.getRandomQuestionsByCategory(1, limit: 1);
        expect(questions.first.options, isA<List<String>>());
        expect(questions.first.options.length, greaterThan(0));
      });
    });

    group('getQuestionById', () {
      test('returns question by id', () async {
        final q = await repo.getQuestionById(1);
        expect(q, isNotNull);
        expect(q!.correctAnswer, 0);
        expect(q.questionText, 'Question 1');
      });

      test('returns null for non-existent id', () async {
        final q = await repo.getQuestionById(999);
        expect(q, isNull);
      });
    });

    group('getQuestionsByIds', () {
      test('returns questions matching given ids', () async {
        final questions = await repo.getQuestionsByIds([1, 3]);
        expect(questions.length, 2);
      });

      test('returns empty list for empty ids', () async {
        final questions = await repo.getQuestionsByIds([]);
        expect(questions, isEmpty);
      });
    });

    group('getCategoryQuestionCount', () {
      test('returns correct count for category with questions', () async {
        final count = await repo.getCategoryQuestionCount(1);
        expect(count, 2);
      });

      test('returns 0 for category with no questions', () async {
        final count = await repo.getCategoryQuestionCount(999);
        expect(count, 0);
      });
    });
  });
}
