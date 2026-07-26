import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ccse_prep/database/database_helper.dart';
import 'package:ccse_prep/providers/onboarding_provider.dart';
import 'package:ccse_prep/providers/providers.dart';
import 'package:ccse_prep/repositories/onboarding_repository.dart';
import 'package:ccse_prep/routing/app_router.dart';
import 'package:ccse_prep/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  await DatabaseHelper.instance.database;

  runApp(
    ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(
          OnboardingRepository(prefs),
        ),
        onboardingProvider.overrideWith(
          (ref) => OnboardingNotifier(
            OnboardingRepository(prefs),
            prefs.getBool('onboarding_complete') ?? false,
          ),
        ),
      ],
      child: const CcsePrepApp(),
    ),
  );
}

class CcsePrepApp extends ConsumerStatefulWidget {
  const CcsePrepApp({super.key});

  @override
  ConsumerState<CcsePrepApp> createState() => _CcsePrepAppState();
}

class _CcsePrepAppState extends ConsumerState<CcsePrepApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final onboarding = ref.read(onboardingProvider);
    _router = createRouter(onboarding);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CCSE Prep',
      theme: AppTheme.light(),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
