import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';

import 'package:ccse_prep/database/schema.dart';
import 'package:ccse_prep/models/level.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> get databaseForTesting async {
    return await _initDatabase();
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = '$dbDir/$kDatabaseName';

    final dbFile = File(dbPath);
    if (!await dbFile.exists()) {
      final tmpPath = '$dbPath.tmp';
      final tmpFile = File(tmpPath);
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }

      final bundledBytes = await rootBundle.load(kBundledDbAsset);
      final buffered = bundledBytes.buffer.asUint8List();
      await tmpFile.writeAsBytes(buffered, flush: true);
      await tmpFile.rename(dbPath);
    }

    return await openDatabase(
      dbPath,
      version: kDatabaseVersion,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys=ON');
        for (final stmt in kAppTableStatements) {
          await db.execute(stmt);
        }
        for (final stmt in kIndexStatements) {
          await db.execute(stmt);
        }
        await _migrateInProgressQuiz(db);
        await _defensiveInit(db);
        await _cleanOrphans(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.execute('PRAGMA foreign_keys=OFF');
        await db.execute('PRAGMA foreign_keys=ON');
      },
    );
  }

  Future<void> _migrateInProgressQuiz(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(InProgressQuiz)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('isPaused')) {
      await db.execute(
        'ALTER TABLE InProgressQuiz ADD COLUMN isPaused INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!columnNames.contains('pauseStartMs')) {
      await db.execute(
        'ALTER TABLE InProgressQuiz ADD COLUMN pauseStartMs INTEGER',
      );
    }
  }

  Future<void> _defensiveInit(Database db) async {
    final progressRows =
        await db.query('UserProgress', where: 'id = 1', limit: 1);
    if (progressRows.isEmpty) {
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('UserProgress', {
        'id': 1,
        'totalPoints': 0,
        'level': Level.bronze.name,
        'correctStreak': 0,
        'dailyStreakDays': 0,
        'lastQuizDateUtc': null,
        'questionsVersion': 1,
        'createdAt': now,
        'updatedAt': now,
      });
    }
  }

  Future<void> _cleanOrphans(Database db) async {
    final cutoff =
        DateTime.now().toUtc().subtract(const Duration(hours: 24)).millisecondsSinceEpoch;
    final orphans = await db.query(
      'QuizResult',
      where: 'timeTakenSeconds = 0 AND id IN '
          '(SELECT quizResultId FROM InProgressQuiz WHERE lastUpdatedMs < ?)',
      whereArgs: [cutoff],
    );
    for (final row in orphans) {
      final quizResultId = row['id'] as int;
      await db
          .delete('QuestionAnswer', where: 'quizResultId = ?', whereArgs: [quizResultId]);
      await db
          .delete('InProgressQuiz', where: 'quizResultId = ?', whereArgs: [quizResultId]);
      await db.delete('QuizResult', where: 'id = ?', whereArgs: [quizResultId]);
    }
  }
}
