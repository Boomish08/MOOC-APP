import 'package:shared_preferences/shared_preferences.dart';

class OnboardingStore {
  static const completedKey = 'notifyloop.onboarding.completed.v1';

  Future<bool> hasCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(completedKey) ?? false;
  }

  Future<void> markCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(completedKey, true);
  }
}
