import 'package:flutter/material.dart';
import '../constants/app_dimensions.dart';
import 'app_palette.dart';
import 'app_text_style.dart';

abstract class AppTheme {
  static ThemeData get light => _build(AppPalette.light, Brightness.light);
  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette c, Brightness brightness) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDim.rM),
          borderSide: BorderSide(color: color, width: width),
        );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDim.rM),
    );

    final textTheme = TextTheme(
      displayLarge: AppTextStyle.display,
      headlineMedium: AppTextStyle.headline,
      titleLarge: AppTextStyle.title,
      titleMedium: AppTextStyle.subtitle,
      bodyLarge: AppTextStyle.bodyLarge,
      bodyMedium: AppTextStyle.body,
      bodySmall: AppTextStyle.caption,
      labelLarge: AppTextStyle.button,
      labelSmall: AppTextStyle.overline,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      extensions: [c],
      dividerColor: c.divider,
      splashFactory: InkRipple.splashFactory,
      splashColor: c.textPrimary.withValues(alpha: 0.06),
      highlightColor: Colors.transparent,

      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.primary,
        onPrimary: c.onPrimary,
        secondary: c.textSecondary,
        onSecondary: c.background,
        error: c.error,
        onError: Colors.white,
        surface: c.background,
        onSurface: c.textPrimary,
        outline: c.border,
      ),

      textTheme: textTheme.copyWith(
        bodySmall: textTheme.bodySmall?.copyWith(color: c.textSecondary),
        labelSmall: textTheme.labelSmall?.copyWith(color: c.textSecondary),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyle.title.copyWith(color: c.textPrimary),
        iconTheme: IconThemeData(color: c.textPrimary),
      ),

      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rM),
          side: BorderSide(color: c.border),
        ),
      ),

      // Full-width by default (Size.fromHeight). Inside a Row, wrap in Expanded.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.surfaceVariant,
          disabledForegroundColor: c.textDisabled,
          elevation: 0,
          minimumSize: Size.fromHeight(AppDim.buttonHeight),
          shape: shape,
          textStyle: AppTextStyle.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          disabledForegroundColor: c.textDisabled,
          side: BorderSide(color: c.border),
          minimumSize: Size.fromHeight(AppDim.buttonHeight),
          shape: shape,
          textStyle: AppTextStyle.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.textPrimary,
          disabledForegroundColor: c.textDisabled,
          shape: shape,
          textStyle: AppTextStyle.button,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppDim.m,
          vertical: AppDim.m,
        ),
        hintStyle: AppTextStyle.body.copyWith(color: c.textDisabled),
        labelStyle: AppTextStyle.body.copyWith(color: c.textSecondary),
        floatingLabelStyle: AppTextStyle.caption.copyWith(color: c.textPrimary),
        errorStyle: AppTextStyle.caption.copyWith(color: c.error),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        border: border(c.border),
        enabledBorder: border(c.border),
        focusedBorder: border(c.primary, 1.5),
        errorBorder: border(c.error),
        focusedErrorBorder: border(c.error, 1.5),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: AppDim.navBarHeight,
        indicatorColor: c.surfaceVariant,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              size: AppDim.iconM,
              color: s.contains(WidgetState.selected)
                  ? c.textPrimary
                  : c.textDisabled,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((s) =>
            AppTextStyle.overline.copyWith(
              color: s.contains(WidgetState.selected)
                  ? c.textPrimary
                  : c.textDisabled,
            )),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rM),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primary,
        labelStyle: AppTextStyle.caption.copyWith(color: c.textPrimary),
        secondaryLabelStyle: AppTextStyle.caption.copyWith(color: c.onPrimary),
        checkmarkColor: c.onPrimary,
        side: BorderSide(color: c.border),
        shape: const StadiumBorder(),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: AppTextStyle.title.copyWith(color: c.textPrimary),
        contentTextStyle: AppTextStyle.body.copyWith(color: c.textSecondary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rXL),
          side: BorderSide(color: c.border),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rXL)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surface,
        elevation: 0,
        contentTextStyle: AppTextStyle.body.copyWith(color: c.textPrimary),
        actionTextColor: c.textPrimary,
        insetPadding: EdgeInsets.all(AppDim.m),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rM),
          side: BorderSide(color: c.border),
        ),
      ),

      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? c.onPrimary : c.textSecondary),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? c.primary : c.surfaceVariant),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.transparent : c.border),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surfaceVariant,
        circularTrackColor: c.surfaceVariant,
      ),
    );
  }
}
