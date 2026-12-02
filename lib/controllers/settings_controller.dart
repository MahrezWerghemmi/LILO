import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.light,
  });

  final Locale locale;
  final ThemeMode themeMode;

  AppSettings copyWith({Locale? locale, ThemeMode? themeMode}) => AppSettings(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
      );
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    unawaited(_restore());
    return const AppSettings();
  }

  void setLanguage(String languageCode) {
    state = state.copyWith(locale: Locale(languageCode));
    unawaited(_persist());
  }

  void toggleTheme() {
    state = state.copyWith(
      themeMode:
          state.themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
    );
    unawaited(_persist());
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final language = preferences.getString('settings.language') ?? 'en';
    final darkMode = preferences.getBool('settings.darkMode') ?? false;
    state = AppSettings(
      locale: Locale(language),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
    );
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('settings.language', state.locale.languageCode);
    await preferences.setBool(
      'settings.darkMode',
      state.themeMode == ThemeMode.dark,
    );
  }
}
