import 'package:shared_preferences/shared_preferences.dart';

/// Shown on Help and Profile. Keep in step with `version:` in pubspec.yaml.
const appVersion = '1.0.4';
const appBuild = 5;

/// Support contact used on the website too.
const supportEmail = 'support@brogetai.com';

/// Remembers that the intro slides were seen, so returning travellers go straight to Home.
abstract final class FirstRun {
  static const _key = 'book_onboarded';

  static Future<bool> seen() async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  static Future<void> markSeen() async => (await SharedPreferences.getInstance()).setBool(_key, true);
}
