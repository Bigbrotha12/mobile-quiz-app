# Production Bug Report: CCSE Prep

Generated: 2026-07-25

## P0 — Crashes / Data Loss

### 1. HomeScreen FutureBuilder recreates future on every build
**File:** `lib/screens/home_screen.dart:83`

```dart
future: _loadProgress(progressRepo, ref),
```

The future is assigned inline in `build()`, so every rebuild (rotation, resume, provider notification) resets the FutureBuilder to loading state and re-runs 3 DB queries. The progress section flickers constantly. The retry button is also broken — `markNeedsBuild()` triggers another rebuild which creates another identical future, not a genuine retry.

**Fix:** Assign `_dashboardFuture` in `initState`, refresh method creates a new future explicitly.

---

### 2. QuizResult.fromMap crashes on unknown mode value
**File:** `lib/models/quiz_result.dart:50`

```dart
mode: QuizMode.values.firstWhere((m) => m.name == map['mode']),
```

No `orElse`. If the DB contains a value that doesn't match any `QuizMode` enum name (corrupted data, future migration), this throws `StateError` and crashes the app on any screen that reads quiz results — results screen, progress screen, home screen.

**Fix:** Add `orElse: () => QuizMode.category`.

---

### 3. GoRouter recreated on every build
**File:** `lib/main.dart:39`

```dart
Widget build(BuildContext context, WidgetRef ref) {
  final onboarding = ref.watch(onboardingProvider);
  final router = createRouter(onboarding);  // new GoRouter every build
```

Every time onboarding state changes, a brand-new GoRouter is created. GoRouter's own docs warn against this — it can lose navigation state, break transitions, and discard route history. The `refreshListenable` pattern is meant to notify an *existing* router, not spawn a new one.

**Fix:** Create the router once (e.g. in `initState` of a `StatefulWidget` or via a provider), and let `refreshListenable` handle updates.

---

### 4. Force-unwrap of nullable categoryId
**File:** `lib/screens/quiz_screen.dart:59`

```dart
final catId = widget.categoryId!;
```

If a user navigates to `/quiz?mode=category` without a `categoryId` param (deep link, malformed URL), `categoryId` is null and this throws. The catch block masks it with a generic "Error al cargar preguntas" message.

**Fix:** Validate before the `!` and show a clear error or redirect.

---

## P1 — Should Fix

### 5. resetQuestionStats / resetAllProgress are non-atomic
**File:** `lib/repositories/progress_repository.dart:263-292`

```dart
Future<void> resetQuestionStats() async {
  await _db.update('QuestionStat', {...});   // step 1
  await _db.update('DailyStats', {...});     // step 2
  await _db.delete('QuestionAnswer');        // step 3
  await _db.delete('QuizResult');            // step 4
}
```

Four separate DB operations with no transaction. If the app is killed between step 2 and step 3, QuestionStats and DailyStats are zeroed but QuestionAnswer rows still exist — inconsistent state. Same risk in `resetAllProgress` which chains even more operations.

**Fix:** Wrap in `db.transaction((txn) async { ... })`.

---

### 6. Pause state lost on app kill
**File:** `lib/providers/quiz_session.dart:347-373` + `lib/models/in_progress_quiz.dart`

When the user pauses, `pauseStartMs` is stored only in memory. The `InProgressQuiz` DB table has no `isPaused` or `pauseStartMs` column. If the app is killed while paused:
- On restore, `restoreFromInProgress` doesn't know the quiz was paused
- The pause duration is silently added to elapsed time
- For simulation mode, this can turn a paused quiz into an expired one

**Fix:** Add `isPaused` and `pauseStartMs` columns to `InProgressQuiz`, persist on pause, restore on resume.

---

### 7. `dynamic` typing bypasses compile-time safety
**File:** `lib/screens/home_screen.dart:120` and `lib/screens/settings_screen.dart:56`

```dart
Future<_ProgressData> _loadProgress(dynamic progressRepo, ...)
```

Using `dynamic` for `progressRepo` defeats Dart's type system. Method name typos or signature changes won't be caught until runtime.

**Fix:** Use `ProgressRepository` type.

---

### 8. Unnecessary `as` casts
**File:** `lib/screens/home_screen.dart:123-124` and `lib/screens/progress_screen.dart:188-192`

```dart
final progress = await progressRepo.getUserProgress() as UserProgress;
final accuracyByCat = await progressRepo.getAccuracyByCategory() as Map<int, double>;
```

These methods already return the correct types. The casts are no-ops that add noise and suggest the types might be wrong.

---

### 9. Timer triggers full widget rebuild every second
**File:** `lib/screens/quiz_screen.dart:100-105`

```dart
_timer = Timer.periodic(const Duration(seconds: 1), (_) {
  if (mounted) setState(() {});
});
```

The entire QuizScreen rebuilds every second just to update the timer display in the AppBar. The question body, options, and progress bar all rebuild unnecessarily. On lower-end devices this can cause jank.

**Fix:** Extract `_TimerDisplay` into a separate `StatefulWidget` that owns its own timer, or use `AnimatedBuilder`/`TweenAnimationBuilder`.

---

## P2 — Worth Noting

### 10. `_cleanOrphans` runs on every cold start, unindexed
**File:** `lib/database/database_helper.dart:90-107`

The orphan cleanup runs in `onOpen` (every app start). The query uses a subselect on `InProgressQuiz.lastUpdatedMs` which has no index. As the table grows, this slows down every cold start.

---

### 11. exitEarly deletes QuizResult but leaves QuestionStats
**File:** `lib/providers/quiz_session.dart:334-345`

When a user exits early, the QuizResult and QuestionAnswers are deleted, but `QuestionStat` records updated by `submitAnswer`/`skipQuestion` calls during the quiz are not rolled back. The user's per-question stats reflect a quiz that doesn't exist in history.

---

### 12. No error boundaries around DB operations

Repository methods throw raw `DatabaseException` on corruption, disk full, or constraint violations. The only error handling is in `QuizScreen._initQuiz`. If a DB write fails during `submitAnswer`, the error propagates unhandled — the user sees no feedback and their answer may be lost.

---

## Summary

| Severity | Count | Key risk |
|----------|-------|----------|
| P0       | 4     | Crashes on edge cases, infinite rebuilds, lost navigation |
| P1       | 5     | Data corruption on reset, pause data loss, performance |
| P2       | 3     | Minor perf, data consistency, missing error handling |

The P0 items are all straightforward fixes. The most impactful single change is fixing the FutureBuilder pattern (#1) — it affects every user on every screen visit.
