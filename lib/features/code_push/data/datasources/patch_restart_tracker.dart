import 'package:shared_preferences/shared_preferences.dart';

abstract class PatchRestartTracker {
  Future<String?> attemptedTransition();
  Future<void> markAttempted(String transition);
  Future<void> clear();
}

class PrefsPatchRestartTracker implements PatchRestartTracker {
  const PrefsPatchRestartTracker();

  static const _key = 'code_push_restart_attempted_transition';

  @override
  Future<String?> attemptedTransition() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  @override
  Future<void> markAttempted(String transition) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, transition);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
