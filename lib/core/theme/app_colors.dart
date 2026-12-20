import 'package:flutter/material.dart';

/// RAW color values only. In UI use `context.colors.xxx` (AppPalette).
/// Theme = strictly black & white.  Status / chart colors live here too.
abstract class AppColors {
  // ---------- Light ----------
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBackground = Color(0xFFF7F7F7);
  static const lightSurfaceVariant = Color(0xFFEDEDED);
  static const lightBorder = Color(0xFFE0E0E0);
  static const lightDivider = Color(0xFFEEEEEE);
  static const lightTextPrimary = Color(0xFF000000);
  static const lightTextSecondary = Color(0xFF5F5F5F);
  static const lightTextDisabled = Color(0xFFA6A6A6);
  static const lightPrimary = Color(0xFF000000);
  static const lightOnPrimary = Color(0xFFFFFFFF);

  // ---------- Dark ----------
  static const darkSurface = Color(0xFF000000);
  static const darkBackground = Color(0xFF121212);
  static const darkSurfaceVariant = Color(0xFF1F1F1F);
  static const darkBorder = Color(0xFF2C2C2C);
  static const darkDivider = Color(0xFF1A1A1A);
  static const darkTextPrimary = Color(0xFFFFFFFF);
  static const darkTextSecondary = Color(0xFFA3A3A3);
  static const darkTextDisabled = Color(0xFF5C5C5C);
  static const darkPrimary = Color(0xFFFFFFFF);
  static const darkOnPrimary = Color(0xFF000000);

  // ---------- Status (light / dark variants for contrast) ----------
  static const lightSuccess = Color(0xFF16A34A);
  static const lightWarning = Color(0xFFD97706);
  static const lightError = Color(0xFFDC2626);
  static const lightInfo = Color(0xFF2563EB);

  static const darkSuccess = Color(0xFF4ADE80);
  static const darkWarning = Color(0xFFFBBF24);
  static const darkError = Color(0xFFF87171);
  static const darkInfo = Color(0xFF60A5FA);

  // ---------- Charts / labels / category tags (same in both themes) ----------
  static const chart = <Color>[
    Color(0xFF2563EB), // blue
    Color(0xFF16A34A), // green
    Color(0xFFF59E0B), // amber
    Color(0xFFEF4444), // red
    Color(0xFF8B5CF6), // violet
    Color(0xFF14B8A6), // teal
    Color(0xFFEC4899), // pink
    Color(0xFF64748B), // slate
  ];

  /// Safe for any index: AppColors.chartAt(category.index)
  static Color chartAt(int i) => chart[i % chart.length];
}