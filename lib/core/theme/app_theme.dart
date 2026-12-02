import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);
  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
        seedColor: AppColors.purple,
        brightness: b,
        surface: dark ? const Color(0xFF201F30) : AppColors.background);
    return ThemeData(
        useMaterial3: true,
        brightness: b,
        colorScheme: scheme,
        scaffoldBackgroundColor: scheme.surface,
        appBarTheme: AppBarTheme(
            backgroundColor: scheme.surface,
            foregroundColor: dark ? Colors.white : AppColors.ink,
            elevation: 0,
            surfaceTintColor: Colors.transparent),
        cardTheme: CardThemeData(
            color: dark ? const Color(0xFF2D2B40) : Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24))),
        textTheme: ThemeData(brightness: b).textTheme.apply(
            bodyColor: dark ? Colors.white : AppColors.ink,
            displayColor: dark ? Colors.white : AppColors.ink),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.purple,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                textStyle: const TextStyle(fontWeight: FontWeight.w700))),
        navigationBarTheme: NavigationBarThemeData(
            backgroundColor: dark ? const Color(0xFF2D2B40) : Colors.white,
            indicatorColor: AppColors.lavender,
            labelTextStyle: WidgetStateProperty.all(
                const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))));
  }
}
