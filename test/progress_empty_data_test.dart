import 'package:flutter_test/flutter_test.dart';

import 'package:ccse_prep/repositories/progress_repository.dart';
import 'widget_test_helpers.dart';

void main() {
  group('ProgressRepository - Empty Data Bug', () {
    late TestContext ctx;

    setUp(() async {
      ctx = await TestContext.create();
      await seedCategories(ctx.db);
      await seedQuestions(ctx.db);
    });

    tearDown(() async {
      await ctx.dispose();
    });

    test('getAccuracyByCategory returns empty map when no QuestionStat data', () async {
      final repo = ProgressRepository(ctx.db);
      
      final result = await repo.getAccuracyByCategory();
      
      expect(result.isEmpty, true, reason: 'Should return empty map when no quiz data');
    });

    test('getAccuracyByCategory excludes categories with 0 answered questions', () async {
      final repo = ProgressRepository(ctx.db);
      
      await ctx.db.insert('QuestionStat', {
        'questionId': 1,
        'timesAnswered': 0,
        'timesCorrect': 0,
        'timesSkipped': 3,
      });
      
      final result = await repo.getAccuracyByCategory();
      
      expect(result.isEmpty, true, 
        reason: 'Should exclude categories where all questions were skipped (0 answered)');
    });

    test('getAccuracyByCategory includes categories with actual answered questions', () async {
      final repo = ProgressRepository(ctx.db);
      
      await ctx.db.insert('QuestionStat', {
        'questionId': 1,
        'timesAnswered': 5,
        'timesCorrect': 3,
        'timesSkipped': 0,
      });
      
      final result = await repo.getAccuracyByCategory();
      
      expect(result.length, 1);
      expect(result[1], 0.6);
    });

    test('getOverallAccuracy returns 0 when no data', () async {
      final repo = ProgressRepository(ctx.db);
      
      final result = await repo.getOverallAccuracy();
      
      expect(result, 0.0);
    });

    test('getDailyStats returns empty list when no data', () async {
      final repo = ProgressRepository(ctx.db);
      
      final result = await repo.getDailyStats(days: 7);
      
      expect(result.isEmpty, true);
    });
  });
}
