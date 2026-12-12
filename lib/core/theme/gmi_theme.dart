import 'package:flutter/material.dart';

class ThemeController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void toggleDark(bool enabled) {
    final next = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode != next) {
      _themeMode = next;
      notifyListeners();
    }
  }
}

class GmiColors {
  static const Color primaryBlue = Color(0xFF1E6BFF);
  static const Color primaryBlueDark = Color(0xFF1554D1);

  // Dark palette (inspired by GMI screenshots)
  static const Color darkBackground = Color(0xFF060E1F);
  static const Color darkSidebar = Color(0xFF081226);
  static const Color darkSurface = Color(0xFF0C1830);
  static const Color darkSurfaceElevated = Color(0xFF11203D);
  static const Color darkBorder = Color(0xFF1C2E52);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Light palette
  static const Color lightBackground = Color(0xFFF3F6FB);
  static const Color lightSidebar = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF8FAFC);
  static const Color lightBorder = Color(0xFFDCE4F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Semantic badges
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);
  static const Color danger = Color(0xFFEF4444);
}

class GmiTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: GmiColors.primaryBlue,
      onPrimary: Colors.white,
      secondary: GmiColors.info,
      onSecondary: Colors.white,
      surface: GmiColors.darkSurface,
      onSurface: GmiColors.darkTextPrimary,
      error: GmiColors.danger,
      onError: Colors.white,
      outline: GmiColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: GmiColors.darkBackground,
      cardColor: GmiColors.darkSurface,
      dividerColor: GmiColors.darkBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: GmiColors.darkSidebar,
        foregroundColor: GmiColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: GmiColors.darkSurfaceElevated,
        hintStyle: const TextStyle(color: GmiColors.darkTextSecondary),
        labelStyle: const TextStyle(color: GmiColors.darkTextSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: GmiColors.primaryBlue,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GmiColors.primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: GmiColors.darkTextPrimary,
          side: const BorderSide(color: GmiColors.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: GmiColors.primaryBlue,
      onPrimary: Colors.white,
      secondary: GmiColors.info,
      onSecondary: Colors.white,
      surface: GmiColors.lightSurface,
      onSurface: GmiColors.lightTextPrimary,
      error: GmiColors.danger,
      onError: Colors.white,
      outline: GmiColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: GmiColors.lightBackground,
      cardColor: GmiColors.lightSurface,
      dividerColor: GmiColors.lightBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: GmiColors.lightSidebar,
        foregroundColor: GmiColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: GmiColors.lightSurfaceElevated,
        hintStyle: const TextStyle(color: GmiColors.lightTextSecondary),
        labelStyle: const TextStyle(color: GmiColors.lightTextSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: GmiColors.primaryBlue,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: GmiColors.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GmiColors.primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: GmiColors.lightTextPrimary,
          side: const BorderSide(color: GmiColors.lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
