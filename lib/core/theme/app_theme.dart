import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import 'app_palette.dart';
import 'app_text_style.dart';

abstract class AppTheme {
  static ThemeData get light => _build(AppPalette.light, Brightness.light);
  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette c, Brightness brightness) {
    OutlineInputBorder border(
      Color color, [
      double width = AppDim.borderWidth,
    ]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDim.rM),
      borderSide: BorderSide(color: color, width: width),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDim.rM),
    );
    final sheetShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rXL)),
    );

    final buttonStyle = AppTextStyle.buttonLabel;
    final labelStyle = AppTextStyle.captionLabel;

    final textTheme = TextTheme(
      displayLarge: AppTextStyle.xxxl,
      headlineMedium: AppTextStyle.xl,
      titleLarge: AppTextStyle.l,
      titleMedium: AppTextStyle.m,
      bodyLarge: AppTextStyle.bodyLarge,
      bodyMedium: AppTextStyle.s,
      bodySmall: AppTextStyle.xs,
      labelLarge: buttonStyle,
      labelSmall: labelStyle,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    WidgetStateProperty<Color?> interactiveOverlay(Color color) =>
        WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.transparent;
          if (states.contains(WidgetState.pressed)) {
            return color.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.focused)) {
            return color.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.hovered)) {
            return color.withValues(alpha: AppPalette.alphaHover);
          }
          return c.transparent;
        });

    final inputTheme = InputDecorationTheme(
      filled: true,
      isDense: true,
      fillColor: c.surfaceVariant,
      constraints: BoxConstraints(minHeight: AppDim.inputHeight),
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppDim.inputHorizontalPadding,
        vertical: AppDim.inputVerticalPadding,
      ),
      hintStyle: AppTextStyle.s.copyWith(color: c.textDisabled),
      labelStyle: AppTextStyle.s.copyWith(color: c.textSecondary),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
        final color = states.contains(WidgetState.error)
            ? c.error
            : states.contains(WidgetState.disabled)
            ? c.textDisabled
            : states.contains(WidgetState.focused)
            ? c.primaryText
            : c.textSecondary;
        return AppTextStyle.xs.copyWith(
          color: color,
          fontWeight: states.contains(WidgetState.focused)
              ? FontWeight.w600
              : FontWeight.w500,
        );
      }),
      helperStyle: AppTextStyle.xs.copyWith(color: c.textSecondary),
      errorStyle: AppTextStyle.xxs.copyWith(
        color: c.error,
        fontWeight: FontWeight.w500,
      ),
      prefixIconColor: c.iconSecondary,
      suffixIconColor: c.iconSecondary,
      border: border(c.border),
      enabledBorder: border(c.border),
      focusedBorder: border(c.primaryText, AppDim.emphasisBorderWidth),
      disabledBorder: border(
        c.border.withValues(alpha: AppPalette.alphaDisabledBorder),
      ),
      errorBorder: border(c.error, AppDim.softBorderWidth),
      focusedErrorBorder: border(c.error, AppDim.emphasisBorderWidth),
    );

    final dialogBarrier = c.shadow.withValues(alpha: AppPalette.alphaBarrier);

    final textButtonStyle = TextButton.styleFrom(
      foregroundColor: c.primaryText,
      disabledForegroundColor: c.buttonDisabledText,
      surfaceTintColor: c.transparent,
      shape: shape,
      textStyle: buttonStyle,
    );

    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll<Color?>(c.surfaceElevated),
      shadowColor: WidgetStatePropertyAll<Color?>(c.shadow),
      surfaceTintColor: WidgetStatePropertyAll<Color?>(c.transparent),
      elevation: const WidgetStatePropertyAll<double?>(AppDim.overlayElevation),
      side: const WidgetStatePropertyAll<BorderSide?>(BorderSide.none),
      shape: WidgetStatePropertyAll<OutlinedBorder?>(shape),
      minimumSize: WidgetStatePropertyAll<Size?>(
        const Size(AppDim.menuMinWidth, 0),
      ),
      maximumSize: const WidgetStatePropertyAll<Size?>(Size.infinite),
      visualDensity: VisualDensity.standard,
    );

    final chipBackground = WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.disabled)) {
        return states.contains(WidgetState.selected)
            ? c.primary.withValues(alpha: AppPalette.alphaDisabledMedium)
            : c.surfaceVariant.withValues(alpha: AppPalette.alphaDisabled);
      }
      if (states.contains(WidgetState.selected)) return c.primary;
      return c.surfaceVariant;
    });

    final chipLabelColor = WidgetStateColor.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return states.contains(WidgetState.disabled)
            ? c.onPrimary.withValues(alpha: AppPalette.alphaDisabledStrong)
            : c.onPrimary;
      }
      if (states.contains(WidgetState.disabled)) return c.textDisabled;
      return c.textPrimary;
    });

    final chipSelectedLabelColor = WidgetStateColor.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return c.onPrimary.withValues(alpha: AppPalette.alphaDisabledStrong);
      }
      return c.onPrimary;
    });

    final segmentBackground = WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.disabled)) {
        return states.contains(WidgetState.selected)
            ? c.primaryContainer.withValues(
                alpha: AppPalette.alphaDisabledBorder,
              )
            : c.surfaceVariant.withValues(alpha: AppPalette.alphaDisabled);
      }
      if (states.contains(WidgetState.selected)) return c.primaryContainer;
      return c.surfaceVariant;
    });

    final segmentForeground = WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.disabled)) {
        return states.contains(WidgetState.selected)
            ? c.onPrimaryContainer.withValues(
                alpha: AppPalette.alphaDisabledSubtle,
              )
            : c.textDisabled;
      }
      if (states.contains(WidgetState.selected)) return c.onPrimaryContainer;
      return c.textPrimary;
    });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      disabledColor: c.textDisabled,
      focusColor: c.primaryText.withValues(alpha: AppPalette.alphaTint),
      hoverColor: c.primaryText.withValues(alpha: AppPalette.alphaHover),
      extensions: [c],
      dividerColor: c.divider,
      splashFactory: InkRipple.splashFactory,
      splashColor: c.textPrimary.withValues(alpha: AppPalette.alphaSplash),
      highlightColor: c.transparent,

      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.primary,
        onPrimary: c.onPrimary,
        primaryContainer: c.primaryContainer,
        onPrimaryContainer: c.onPrimaryContainer,
        secondary: c.textSecondary,
        onSecondary: c.background,
        secondaryContainer: c.primaryContainer,
        onSecondaryContainer: c.onPrimaryContainer,
        tertiary: c.primary,
        onTertiary: c.onPrimary,
        tertiaryContainer: c.primaryContainer,
        onTertiaryContainer: c.onPrimaryContainer,
        error: c.error,
        onError: c.onError,
        errorContainer: c.errorBg,
        onErrorContainer: c.error,
        surface: c.background,
        onSurface: c.textPrimary,
        onSurfaceVariant: c.textSecondary,
        surfaceDim: c.background,
        surfaceBright: c.surface,
        surfaceContainerLowest: c.surface,
        surfaceContainerLow: c.surface,
        surfaceContainer: c.surface,
        surfaceContainerHigh: c.surfaceElevated,
        surfaceContainerHighest: c.surfaceVariant,
        outline: c.border,
        outlineVariant: c.divider,
        shadow: c.shadow,
        scrim: c.shadow,
        inverseSurface: c.textPrimary,
        onInverseSurface: c.surface,
        inversePrimary: c.primaryText,
        surfaceTint: c.transparent,
      ),

      textTheme: textTheme.copyWith(
        bodySmall: textTheme.bodySmall?.copyWith(color: c.textSecondary),
        labelSmall: textTheme.labelSmall?.copyWith(color: c.textSecondary),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: c.transparent,
        shadowColor: c.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyle.l.copyWith(color: c.textPrimary),
        iconTheme: IconThemeData(color: c.iconPrimary),
      ),

      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: c.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rM),
        ),
      ),

      // Full-width by default (Size.fromHeight). Inside a Row, wrap in Expanded.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.buttonFilledBackground,
          foregroundColor: c.buttonFilledText,
          disabledBackgroundColor: c.buttonDisabledBackground,
          disabledForegroundColor: c.buttonDisabledText,
          shadowColor: c.transparent,
          surfaceTintColor: c.transparent,
          elevation: 0,
          minimumSize: Size.fromHeight(AppDim.mediumButtonHeight),
          shape: shape,
          textStyle: buttonStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.buttonOutlinedBackground,
          foregroundColor: c.buttonOutlinedText,
          disabledBackgroundColor: c.buttonDisabledBackground,
          disabledForegroundColor: c.buttonDisabledText,
          shadowColor: c.transparent,
          surfaceTintColor: c.transparent,
          elevation: 0,
          side: BorderSide.none,
          minimumSize: Size.fromHeight(AppDim.mediumButtonHeight),
          shape: shape,
          textStyle: buttonStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: textButtonStyle),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (states) => states.contains(WidgetState.disabled)
                ? c.iconDisabled
                : c.iconPrimary,
          ),
          overlayColor: interactiveOverlay(c.primaryText),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.buttonFilledBackground,
        foregroundColor: c.buttonFilledIcon,
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primaryText,
        selectionColor: c.primaryText.withValues(
          alpha: AppPalette.alphaSelection,
        ),
        selectionHandleColor: c.primaryText,
      ),

      inputDecorationTheme: inputTheme,

      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.surfaceElevated,
        elevation: 0,
        shape: shape,
        helpTextStyle: AppTextStyle.xxs.copyWith(
          color: c.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        hourMinuteColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.primaryContainer
              : c.surfaceVariant,
        ),
        hourMinuteTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.onPrimaryContainer
              : c.textPrimary,
        ),
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rS),
        ),
        dialBackgroundColor: c.surfaceVariant,
        dialHandColor: c.primary,
        dialTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.onPrimary
              : c.textPrimary,
        ),
        dayPeriodColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.primaryContainer
              : c.transparent,
        ),
        dayPeriodTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.onPrimaryContainer
              : c.textSecondary,
        ),
        dayPeriodBorderSide: BorderSide(
          color: c.border,
          width: AppDim.borderWidth,
        ),
        dayPeriodShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rS),
        ),
        entryModeIconColor: c.iconBrand,
        timeSelectorSeparatorColor: WidgetStatePropertyAll<Color?>(
          c.textPrimary,
        ),
        cancelButtonStyle: textButtonStyle,
        confirmButtonStyle: textButtonStyle,
      ),

      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surfaceElevated,
        shadowColor: c.transparent,
        surfaceTintColor: c.transparent,
        elevation: 0,
        shape: shape,
        headerBackgroundColor: c.surfaceVariant,
        headerForegroundColor: c.textPrimary,
        todayBorder: BorderSide(
          color: c.primaryText,
          width: AppDim.softBorderWidth,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.textDisabled;
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.primaryText;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.transparent;
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.transparent;
        }),
        dayForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.textDisabled;
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) {
            return states.contains(WidgetState.selected)
                ? c.surfaceVariant
                : c.transparent;
          }
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.transparent;
        }),
        dayOverlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.transparent;
          final base = states.contains(WidgetState.selected)
              ? c.onPrimary
              : c.primaryText;
          if (states.contains(WidgetState.pressed)) {
            return base.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.focused)) {
            return base.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.hovered)) {
            return base.withValues(alpha: AppPalette.alphaHover);
          }
          return c.transparent;
        }),
        yearForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.textDisabled;
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.textSecondary;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) {
            return states.contains(WidgetState.selected)
                ? c.surfaceVariant
                : c.transparent;
          }
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.transparent;
        }),
        yearOverlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) return c.transparent;
          final base = states.contains(WidgetState.selected)
              ? c.onPrimary
              : c.primaryText;
          if (states.contains(WidgetState.pressed)) {
            return base.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.focused)) {
            return base.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.hovered)) {
            return base.withValues(alpha: AppPalette.alphaHover);
          }
          return c.transparent;
        }),
        rangePickerBackgroundColor: c.surfaceElevated,
        rangePickerShadowColor: c.transparent,
        rangePickerSurfaceTintColor: c.transparent,
        rangePickerElevation: 0,
        rangePickerShape: shape,
        rangePickerHeaderBackgroundColor: c.surfaceVariant,
        rangePickerHeaderForegroundColor: c.textPrimary,
        rangeSelectionBackgroundColor: c.primaryContainer,
        rangeSelectionOverlayColor: WidgetStateProperty.resolveWith<Color?>((
          states,
        ) {
          if (states.contains(WidgetState.disabled)) return c.transparent;
          if (states.contains(WidgetState.pressed)) {
            return c.primaryText.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.focused)) {
            return c.primaryText.withValues(alpha: AppPalette.alphaTint);
          }
          if (states.contains(WidgetState.hovered)) {
            return c.primaryText.withValues(alpha: AppPalette.alphaHover);
          }
          return c.transparent;
        }),
        dividerColor: c.divider,
        subHeaderForegroundColor: c.textSecondary,
        cancelButtonStyle: textButtonStyle,
        confirmButtonStyle: textButtonStyle,
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: c.surfaceElevated,
        shadowColor: c.shadow,
        surfaceTintColor: c.transparent,
        elevation: AppDim.overlayElevation,
        shape: shape,
        textStyle: AppTextStyle.s.copyWith(color: c.textPrimary),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => buttonStyle.copyWith(
            color: states.contains(WidgetState.disabled)
                ? c.textDisabled
                : c.textPrimary,
          ),
        ),
        iconColor: c.iconBrand,
      ),
      menuTheme: MenuThemeData(style: menuStyle),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (states) => states.contains(WidgetState.disabled)
                ? c.textDisabled
                : c.textPrimary,
          ),
          iconColor: WidgetStateProperty.resolveWith<Color?>(
            (states) => states.contains(WidgetState.disabled)
                ? c.iconDisabled
                : c.iconSecondary,
          ),
          overlayColor: interactiveOverlay(c.primaryText),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: AppTextStyle.bodyLarge.copyWith(color: c.textPrimary),
        disabledColor: c.textDisabled,
        inputDecorationTheme: inputTheme,
        menuStyle: menuStyle,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.background,
        surfaceTintColor: c.transparent,
        elevation: 0,
        height: AppDim.navBarHeight,
        indicatorColor: c.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: AppDim.mediumIconSize,
            color: s.contains(WidgetState.selected)
                ? c.primary
                : c.iconSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => labelStyle.copyWith(
            color: s.contains(WidgetState.selected)
                ? c.primary
                : c.textSecondary,
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        color: chipBackground,
        backgroundColor: c.surfaceVariant,
        selectedColor: c.primary,
        disabledColor: c.surfaceVariant.withValues(
          alpha: AppPalette.alphaDisabled,
        ),
        secondarySelectedColor: c.primary,
        shadowColor: c.transparent,
        selectedShadowColor: c.transparent,
        surfaceTintColor: c.transparent,
        elevation: 0,
        pressElevation: 0,
        checkmarkColor: c.iconOnPrimary,
        labelStyle: AppTextStyle.xs.copyWith(color: chipLabelColor),
        secondaryLabelStyle: AppTextStyle.xs.copyWith(
          color: chipSelectedLabelColor,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: segmentBackground,
          foregroundColor: segmentForeground,
          iconColor: segmentForeground,
          overlayColor: interactiveOverlay(c.primaryText),
          side: const WidgetStatePropertyAll<BorderSide?>(BorderSide.none),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceElevated,
        surfaceTintColor: c.transparent,
        shadowColor: c.transparent,
        elevation: 0,
        barrierColor: dialogBarrier,
        iconColor: c.iconBrand,
        titleTextStyle: AppTextStyle.l.copyWith(color: c.textPrimary),
        contentTextStyle: AppTextStyle.s.copyWith(color: c.textSecondary),
        shape: shape,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceElevated,
        modalBackgroundColor: c.surfaceElevated,
        surfaceTintColor: c.transparent,
        shadowColor: c.transparent,
        elevation: 0,
        modalElevation: 0,
        modalBarrierColor: dialogBarrier,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: sheetShape,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceElevated,
        elevation: 0,
        contentTextStyle: AppTextStyle.s.copyWith(color: c.textPrimary),
        actionTextColor: c.primaryText,
        disabledActionTextColor: c.textDisabled,
        closeIconColor: c.iconSecondary,
        insetPadding: EdgeInsets.all(AppDim.m),
        shape: shape,
      ),

      dividerTheme: DividerThemeData(
        color: c.divider,
        thickness: AppDim.borderWidth,
        space: AppDim.borderWidth,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) {
            return states.contains(WidgetState.selected)
                ? c.onPrimaryContainer
                : c.textDisabled;
          }
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) {
            return states.contains(WidgetState.selected)
                ? c.primary.withValues(alpha: AppPalette.alphaDisabledSubtle)
                : c.surfaceVariant.withValues(alpha: AppPalette.alphaDisabled);
          }
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.surfaceVariant;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.disabled)) {
            return c.border.withValues(alpha: AppPalette.alphaDisabledBorder);
          }
          if (states.contains(WidgetState.selected)) return c.transparent;
          return c.border;
        }),
        overlayColor: interactiveOverlay(c.primaryText),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surfaceVariant,
        circularTrackColor: c.surfaceVariant,
      ),
    );
  }
}
