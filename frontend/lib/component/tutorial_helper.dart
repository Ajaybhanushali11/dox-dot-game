import 'package:shared_preferences/shared_preferences.dart';

class TutorialHelper {
  static const String _firstTimeKey = 'first_time_computer_mode';

  /// ✅ Check karo ki ye first-time hai ya nahi
  static Future<bool> isFirstTimeComputerMode() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_firstTimeKey) ?? true; // Default: True (First Time)
  }

  /// ✅ Jab tutorial complete ho jaye to save karo
  static Future<void> setTutorialShown() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstTimeKey, false);
  }
}
