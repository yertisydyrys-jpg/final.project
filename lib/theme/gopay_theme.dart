import 'package:flutter/material.dart';

abstract final class GoPayTheme {
  static const lightBackground = Color(0xFFF4F7FC);
  static const darkBackground = Color(0xFF080F1E);
  static const lightSurface = Color(0xFFFFFFFF);
  static const darkSurface = Color(0xFF111D32);
  static const lightNavy = Color(0xFF0B1F3A);
  static const darkNavy = Color(0xFFDCE8FF);
  static const lightPrimary = Color(0xFF175CFF);
  static const darkPrimary = Color(0xFF699AFF);
  static const lightSecondary = Color(0xFF64748B);
  static const darkSecondary = Color(0xFF94A3B8);
  static const lightIncome = Color(0xFF087F5B);
  static const darkIncome = Color(0xFF38D9A9);
  static const lightExpense = Color(0xFFD63D52);
  static const darkExpense = Color(0xFFFF7888);

  static final ThemeData light = _buildTheme(
    brightness: Brightness.light,
    background: lightBackground,
    surface: lightSurface,
    navy: lightNavy,
    primary: lightPrimary,
    secondary: lightSecondary,
    income: lightIncome,
    expense: lightExpense,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onIncome: Colors.white,
    onExpense: Colors.white,
  );

  static final ThemeData dark = _buildTheme(
    brightness: Brightness.dark,
    background: darkBackground,
    surface: darkSurface,
    navy: darkNavy,
    primary: darkPrimary,
    secondary: darkSecondary,
    income: darkIncome,
    expense: darkExpense,
    onPrimary: darkBackground,
    onSecondary: darkBackground,
    onIncome: darkBackground,
    onExpense: darkBackground,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color navy,
    required Color primary,
    required Color secondary,
    required Color income,
    required Color expense,
    required Color onPrimary,
    required Color onSecondary,
    required Color onIncome,
    required Color onExpense,
  }) {
    final colorScheme = brightness == Brightness.light
        ? ColorScheme.light(
            primary: primary,
            onPrimary: onPrimary,
            secondary: secondary,
            onSecondary: onSecondary,
            tertiary: income,
            onTertiary: onIncome,
            error: expense,
            onError: onExpense,
            surface: surface,
            onSurface: navy,
            onSurfaceVariant: secondary,
            outline: secondary,
            surfaceTint: primary,
          )
        : ColorScheme.dark(
            primary: primary,
            onPrimary: onPrimary,
            secondary: secondary,
            onSecondary: onSecondary,
            tertiary: income,
            onTertiary: onIncome,
            error: expense,
            onError: onExpense,
            surface: surface,
            onSurface: navy,
            onSurfaceVariant: secondary,
            outline: secondary,
            surfaceTint: primary,
          );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      useMaterial3: true,
    );
  }
}
