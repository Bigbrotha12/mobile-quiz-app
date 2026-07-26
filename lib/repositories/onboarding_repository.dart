import 'package:shared_preferences/shared_preferences.dart';

class OnboardingRepository {
  static const _key = 'onboarding_complete';

  final SharedPreferences _prefs;

  OnboardingRepository(this._prefs);

  bool isComplete() => _prefs.getBool(_key) ?? false;

  Future<void> markComplete() async {
    await _prefs.setBool(_key, true);
  }
}
