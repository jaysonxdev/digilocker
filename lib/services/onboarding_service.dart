import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingState extends ChangeNotifier {
  static const _key = 'has_seen_intro';

  bool _hasSeenIntro;

  OnboardingState(this._hasSeenIntro);

  bool get hasSeenIntro => _hasSeenIntro;

  Future<void> markSeen() async {
    if (_hasSeenIntro) return;
    _hasSeenIntro = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
