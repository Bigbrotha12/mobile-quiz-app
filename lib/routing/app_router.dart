import 'package:go_router/go_router.dart';

import 'package:ccse_prep/providers/onboarding_provider.dart';
import 'package:ccse_prep/routing/app_shell.dart';
import 'package:ccse_prep/screens/achievements_screen.dart';
import 'package:ccse_prep/screens/category_selection_screen.dart';
import 'package:ccse_prep/screens/home_screen.dart';
import 'package:ccse_prep/screens/onboarding_screen.dart';
import 'package:ccse_prep/screens/progress_screen.dart';
import 'package:ccse_prep/screens/quiz_results_screen.dart';
import 'package:ccse_prep/screens/quiz_review_screen.dart';
import 'package:ccse_prep/screens/quiz_screen.dart';
import 'package:ccse_prep/screens/settings_screen.dart';

GoRouter createRouter(OnboardingNotifier onboarding) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: onboarding,
    redirect: (context, state) {
      final isOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarding.isComplete && !isOnboarding) {
        return '/onboarding';
      }
      if (onboarding.isComplete && isOnboarding) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/quiz',
        builder: (context, state) {
          final params = state.uri.queryParameters;
          final mode = params['mode'] ?? 'category';
          final categoryId = int.tryParse(params['categoryId'] ?? '');
          final count = int.tryParse(params['count'] ?? '10') ?? 10;
          return QuizScreen(
            mode: mode,
            categoryId: categoryId,
            questionCount: count,
          );
        },
      ),
      GoRoute(
        path: '/quiz-results',
        builder: (context, state) => const QuizResultsScreen(),
      ),
      GoRoute(
        path: '/quiz-review',
        builder: (context, state) => const QuizReviewScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: 'category-select',
                  builder: (context, state) => const CategorySelectionScreen(),
                ),
                GoRoute(
                  path: 'achievements',
                  builder: (context, state) => const AchievementsScreen(),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/progress',
              builder: (context, state) => const ProgressScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
}
