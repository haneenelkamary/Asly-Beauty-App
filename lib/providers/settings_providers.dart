import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core_providers.dart';

/// Onboarding completion (the go_router redirect reads this).
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(settingsStoreProvider).onboardingDone;

  Future<void> complete() async {
    await ref.read(settingsStoreProvider).setOnboardingDone(true);
    state = true;
  }
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => Locale(ref.read(settingsStoreProvider).languageCode);

  Future<void> set(String code) async {
    await ref.read(settingsStoreProvider).setLanguageCode(code);
    state = Locale(code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => _parse(ref.read(settingsStoreProvider).themeMode);

  static ThemeMode _parse(String value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
    }
    return ThemeMode.light;
  }

  Future<void> set(ThemeMode mode) async {
    await ref.read(settingsStoreProvider).setThemeMode(mode.name);
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// "Is the local admin area unlocked?" Kept in memory on purpose: refreshing the browser locks it again.
class AdminSessionNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Returns true when [pin] matches the saved PIN.
  bool unlock(String pin) {
    final ok = pin == ref.read(settingsStoreProvider).adminPin;
    if (ok) state = true;
    return ok;
  }

  void lock() => state = false;

  Future<void> changePin(String pin) => ref.read(settingsStoreProvider).setAdminPin(pin);
}

final adminSessionProvider = NotifierProvider<AdminSessionNotifier, bool>(AdminSessionNotifier.new);


/// Catalogue layout preference. The selected view is persisted on this device.
class CatalogViewNotifier extends Notifier<String> {
  @override
  String build() => ref.read(settingsStoreProvider).catalogView;

  Future<void> setView(String view) async {
    if (view != 'grid' && view != 'list') return;
    await ref.read(settingsStoreProvider).setCatalogView(view);
    state = view;
  }

  Future<void> toggle() async {
    await setView(state == 'grid' ? 'list' : 'grid');
  }
}

final catalogViewProvider =
    NotifierProvider<CatalogViewNotifier, String>(CatalogViewNotifier.new);
