import 'package:shared_preferences/shared_preferences.dart';

/// Simple app settings kept in SharedPreferences (the database is used for structured data only).
class SettingsStore {
  final SharedPreferences prefs;

  SettingsStore(this.prefs);

  static const _onboardingKey = 'onboarding_done';
  static const _languageKey = 'language_code';
  static const _themeKey = 'theme_mode';
  static const _adminPinKey = 'admin_pin';
  static const _catalogViewKey = 'catalog_view';

  /// Demo PIN of the local admin area. It protects nothing real: it only keeps casual users out of the screens.
  static const defaultAdminPin = '1234';

  bool get onboardingDone => prefs.getBool(_onboardingKey) ?? false;
  Future<void> setOnboardingDone(bool value) => prefs.setBool(_onboardingKey, value);

  /// 'en' or 'ar'. Null means "not chosen yet": the app then starts in English.
  String get languageCode => prefs.getString(_languageKey) ?? 'en';
  Future<void> setLanguageCode(String code) => prefs.setString(_languageKey, code);

  /// 'light', 'dark' or 'system'.
  String get themeMode => prefs.getString(_themeKey) ?? 'light';
  Future<void> setThemeMode(String mode) => prefs.setString(_themeKey, mode);

  String get adminPin => prefs.getString(_adminPinKey) ?? defaultAdminPin;
  Future<void> setAdminPin(String pin) => prefs.setString(_adminPinKey, pin);

  /// 'grid' or 'list'. The catalogue starts in grid mode by default.
  String get catalogView => prefs.getString(_catalogViewKey) ?? 'grid';
  Future<void> setCatalogView(String view) => prefs.setString(_catalogViewKey, view);
}
