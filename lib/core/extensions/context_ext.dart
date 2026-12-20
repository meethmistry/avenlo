import 'package:flutter/material.dart';
import '../theme/app_palette.dart';

extension AppContext on BuildContext {
  /// context.colors.background / .textPrimary / .success ...
  AppPalette get colors => Theme.of(this).extension<AppPalette>()!;

  /// context.text.titleLarge ...
  TextTheme get text => Theme.of(this).textTheme;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
