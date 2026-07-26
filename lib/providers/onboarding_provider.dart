import 'package:flutter/foundation.dart';

import 'package:ccse_prep/repositories/onboarding_repository.dart';

class OnboardingNotifier extends ChangeNotifier {
  final OnboardingRepository _repo;
  bool _isComplete;

  OnboardingNotifier(this._repo, this._isComplete);

  bool get isComplete => _isComplete;

  Future<void> complete() async {
    _isComplete = true;
    await _repo.markComplete();
    notifyListeners();
  }
}
