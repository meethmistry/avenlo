import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import 'app_colors.dart';

/// Theme-aware colors. Access: `context.colors.surface`
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceVariant,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.primary,
    required this.onPrimary,
    required this.primaryText,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.onError,
    required this.splash,
    required this.shadowKey,
    required this.shadowAmbient,
    required this.success,
    required this.successBar,
    required this.warning,
    required this.warningBar,
    required this.error,
    required this.creditDanger,
    required this.progressTrack,
    required this.walletCard,
    required this.walletInactiveCard,
    required this.walletInactiveTextPrimary,
    required this.walletInactiveTextSecondary,
    required this.walletInactiveIcon,
    required this.walletInactiveTile,
    required this.walletInactiveBar,
    required this.walletInactivePillBackground,
    required this.walletInactivePillText,
    required this.walletDescriptionBackground,
    required this.info,
    required this.iconPrimary,
    required this.iconSecondary,
    required this.iconDisabled,
    required this.iconBrand,
    required this.iconOnPrimary,
    required this.iconOnPrimaryContainer,
    required this.iconError,
    required this.iconOnError,
    required this.buttonFilledBackground,
    required this.buttonFilledText,
    required this.buttonFilledIcon,
    required this.buttonPrimaryBorder,
    required this.buttonOutlinedBackground,
    required this.buttonOutlinedText,
    required this.buttonOutlinedIcon,
    required this.buttonSecondaryBackground,
    required this.buttonSecondaryText,
    required this.buttonSecondaryIcon,
    required this.buttonSecondaryBorder,
    required this.buttonDestructiveBackground,
    required this.buttonDestructiveText,
    required this.buttonDestructiveIcon,
    required this.buttonInverseBackground,
    required this.buttonInverseText,
    required this.buttonInverseIcon,
    required this.buttonDisabledBackground,
    required this.buttonDisabledText,
    required this.buttonDisabledIcon,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceVariant;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color primary;
  final Color onPrimary;
  final Color primaryText;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color onError;
  final Color splash;
  final Color shadowKey;
  final Color shadowAmbient;
  final Color success;

  /// Fill color used by progress bars in the success state.
  final Color successBar;
  final Color warning;

  /// Fill color used by progress bars in the warning state.
  final Color warningBar;
  final Color error;

  /// Red used by credit utilization danger states.
  final Color creditDanger;

  /// Neutral track behind credit utilization progress bars.
  final Color progressTrack;

  // ---------- Wallet card roles ----------
  /// Surface for an active wallet card in the wallet list.
  final Color walletCard;

  /// Surface for an inactive wallet card in the wallet list.
  final Color walletInactiveCard;

  /// Name and amount color for inactive wallet cards (matches active cards).
  final Color walletInactiveTextPrimary;

  /// Muted labels and menu icon for inactive wallet cards.
  final Color walletInactiveTextSecondary;

  /// Grey icon and used-credit label color for inactive wallet cards.
  final Color walletInactiveIcon;

  /// Icon tile and bar track for inactive wallet cards.
  final Color walletInactiveTile;

  /// Credit utilization bar fill for inactive wallet cards.
  final Color walletInactiveBar;

  /// Background of the inactive status pill.
  final Color walletInactivePillBackground;

  /// Text color of the inactive status pill.
  final Color walletInactivePillText;

  /// Background of the details screen description box.
  final Color walletDescriptionBackground;

  final Color info;

  // ---------- Icon roles ----------
  /// Standard icon color: black in light theme, white in dark theme.
  final Color iconPrimary;

  /// Muted/secondary icon color.
  final Color iconSecondary;

  /// Disabled icon color.
  final Color iconDisabled;

  /// Brand-colored icon (active tab, text actions, dialogs).
  final Color iconBrand;

  /// Icon on solid primary surfaces.
  final Color iconOnPrimary;

  /// Icon on primary container / tonal brand surfaces.
  final Color iconOnPrimaryContainer;

  /// Error / destructive icon on neutral surfaces.
  final Color iconError;

  /// Icon on solid error surfaces.
  final Color iconOnError;

  // ---------- Button roles ----------
  final Color buttonFilledBackground;
  final Color buttonFilledText;
  final Color buttonFilledIcon;
  final Color buttonPrimaryBorder;

  final Color buttonOutlinedBackground;
  final Color buttonOutlinedText;
  final Color buttonOutlinedIcon;

  final Color buttonSecondaryBackground;
  final Color buttonSecondaryText;
  final Color buttonSecondaryIcon;
  final Color buttonSecondaryBorder;

  final Color buttonDestructiveBackground;
  final Color buttonDestructiveText;
  final Color buttonDestructiveIcon;

  final Color buttonInverseBackground;
  final Color buttonInverseText;
  final Color buttonInverseIcon;

  final Color buttonDisabledBackground;
  final Color buttonDisabledText;
  final Color buttonDisabledIcon;

  // ---------- Shared opacity / alpha tokens ----------
  static const double alphaTint = 0.12;
  static const double alphaTintDark = 0.16;
  static const double alphaWalletIconTint = 0.15;

  /// Stronger tint behind wallet icon badges so they remain visible against
  /// the light theme's surface and field fills.
  static const double alphaBadgeTintLight = 0.24;
  static const double alphaBadgeTintDark = 0.26;
  static const double alphaHover = 0.08;
  static const double alphaSplash = 0.06;
  static const double alphaSelection = 0.28;
  static const double alphaBarrier = 0.55;
  static const double alphaScrim = 0.45;
  static const double alphaShadow = 0.18;
  static const double alphaDisabledStrong = 0.85;
  static const double alphaDisabledMedium = 0.65;
  static const double alphaDisabled = 0.55;
  static const double alphaDisabledSubtle = 0.45;
  static const double alphaDisabledBorder = 0.6;
  static const double alphaPreviewMuted = 0.3;
  static const double alphaPreviewStrong = 0.9;
  static const double alphaPreviewLine = 0.35;
  static const double alphaWalletHeaderTile = 0.18;
  static const double alphaWalletHeaderPill = 0.16;
  static const double alphaFinancialTile = 0.07;
  static const double alphaFinancialTileIcon = 0.15;
  static const double alphaWalletHeaderCircle = 0.08;
  static const double alphaGradientActionMuted = 0.20;
  static const double alphaGradientActionDisabledContent = 0.50;
  static const double alphaGradientInfoBackground = 0.18;

  /// Muted foreground text over gradient surfaces.
  static const double alphaOnGradientMuted = 0.82;

  /// Shade blended into base colors for gradient ends.
  static const double alphaGradientShade = 0.28;

  /// Whether this palette is the dark theme palette.
  bool get isDark => background.computeLuminance() < 0.5;

  /// Soft tinted background derived from any palette or model color.
  /// Dark theme blends a stronger tint over the surface so accent colors
  /// stay visible instead of fading into the dark background.
  Color tint(Color color) => Color.alphaBlend(
    color.withValues(alpha: isDark ? alphaTintDark : alphaTint),
    surface,
  );

  /// Stronger tint used behind wallet icon badges, especially in light theme
  /// where the standard surface tint is too faint to read clearly.
  Color badgeTint(Color color) => Color.alphaBlend(
    color.withValues(alpha: isDark ? alphaBadgeTintDark : alphaBadgeTintLight),
    surface,
  );

  /// 15% wallet-color tint over the active wallet card surface.
  Color walletIconTint(Color color) => Color.alphaBlend(
    color.withValues(alpha: alphaWalletIconTint),
    walletCard,
  );

  /// Soft wallet-card shadow in light theme; none in dark theme.
  List<BoxShadow> get walletCardShadow =>
      isDark ? const <BoxShadow>[] : cardShadow;

  /// Muted field fill used for locked selectors so the field stays readable
  /// while clearly reading as non-editable.
  Color get mutedFieldBackground => Color.alphaBlend(
    surfaceVariant.withValues(alpha: alphaDisabled),
    background,
  );

  // Soft tinted backgrounds for chips / badges / banners.
  Color get successBg => tint(success);
  Color get warningBg => tint(warning);
  Color get errorBg => tint(error);
  Color get infoBg => tint(info);

  // ---------- Wallet details quick actions / financial summary ----------
  Color get summaryTransferOut => isDark
      ? AppColors.darkSummaryTransferOut
      : AppColors.lightSummaryTransferOut;

  /// Light theme uses a 7% tint of the tile's own color; dark theme uses one
  /// shared neutral tile surface.
  Color financialTileBackground(Color color) => isDark
      ? AppColors.darkFinancialTile
      : color.withValues(alpha: alphaFinancialTile);

  /// Shared colors for quick-action buttons placed on the wallet gradient.
  /// These stay the same in light and dark themes.
  Color get gradientActionBackground => AppColors.white;
  Color get gradientActionForeground => AppColors.white;
  Color get gradientActionMutedBackground =>
      AppColors.white.withValues(alpha: alphaGradientActionMuted);
  Color get gradientActionDisabledForeground =>
      AppColors.white.withValues(alpha: alphaGradientActionDisabledContent);
  Color get walletActivateForeground => AppColors.walletActivateForeground;

  // Shared colors that keep the same value in both themes.
  Color get onAccent => AppColors.white;
  Color get shadow => AppColors.black;
  Color get transparent => AppColors.transparent;
  Color get gradientStart => AppColors.gradientStart;
  Color get gradientEnd => AppColors.gradientEnd;
  Color get onGradient => AppColors.white;
  Color get onGradientMuted => AppColors.onGradientMuted;

  /// Two-layer soft card shadow (tight key + broad ambient).
  List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: shadowKey,
      blurRadius: AppDim.shadowKeyBlur,
      offset: Offset(0, AppDim.shadowKeyOffset),
    ),
    BoxShadow(
      color: shadowAmbient,
      blurRadius: AppDim.shadowAmbientBlur,
      spreadRadius: AppDim.shadowAmbientSpread,
      offset: Offset(0, AppDim.shadowAmbientOffset),
    ),
  ];

  static const light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceElevated: AppColors.lightSurfaceElevated,
    surfaceVariant: AppColors.lightSurfaceVariant,
    border: AppColors.lightBorder,
    divider: AppColors.lightDivider,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textDisabled: AppColors.lightTextDisabled,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.onPrimary,
    primaryText: AppColors.lightPrimaryText,
    primaryContainer: AppColors.lightPrimaryContainer,
    onPrimaryContainer: AppColors.lightOnPrimaryContainer,
    onError: AppColors.lightOnError,
    splash: AppColors.lightSurface,
    shadowKey: AppColors.lightShadowKey,
    shadowAmbient: AppColors.lightShadowAmbient,
    success: AppColors.lightSuccess,
    successBar: AppColors.lightSuccessBar,
    warning: AppColors.lightWarning,
    warningBar: AppColors.lightWarningBar,
    error: AppColors.lightError,
    creditDanger: AppColors.lightCreditDanger,
    progressTrack: AppColors.lightProgressTrack,
    walletCard: AppColors.lightWalletCard,
    walletInactiveCard: AppColors.lightWalletInactiveCard,
    walletInactiveTextPrimary: AppColors.lightWalletInactiveTextPrimary,
    walletInactiveTextSecondary: AppColors.lightWalletInactiveTextSecondary,
    walletInactiveIcon: AppColors.lightWalletInactiveIcon,
    walletInactiveTile: AppColors.lightWalletInactiveTile,
    walletInactiveBar: AppColors.lightWalletInactiveBar,
    walletInactivePillBackground: AppColors.lightWalletInactivePillBackground,
    walletInactivePillText: AppColors.lightWalletInactivePillText,
    walletDescriptionBackground: AppColors.lightWalletDescriptionBackground,
    info: AppColors.lightInfo,
    iconPrimary: AppColors.lightIconPrimary,
    iconSecondary: AppColors.lightIconSecondary,
    iconDisabled: AppColors.lightIconDisabled,
    iconBrand: AppColors.lightIconBrand,
    iconOnPrimary: AppColors.lightIconOnPrimary,
    iconOnPrimaryContainer: AppColors.lightIconOnPrimaryContainer,
    iconError: AppColors.lightIconError,
    iconOnError: AppColors.lightIconOnError,
    buttonFilledBackground: AppColors.lightButtonFilledBackground,
    buttonFilledText: AppColors.lightButtonFilledText,
    buttonFilledIcon: AppColors.lightButtonFilledIcon,
    buttonPrimaryBorder: AppColors.lightButtonPrimaryBorder,
    buttonOutlinedBackground: AppColors.lightButtonOutlinedBackground,
    buttonOutlinedText: AppColors.lightButtonOutlinedText,
    buttonOutlinedIcon: AppColors.lightButtonOutlinedIcon,
    buttonSecondaryBackground: AppColors.lightButtonSecondaryBackground,
    buttonSecondaryText: AppColors.lightButtonSecondaryText,
    buttonSecondaryIcon: AppColors.lightButtonSecondaryIcon,
    buttonSecondaryBorder: AppColors.lightButtonSecondaryBorder,
    buttonDestructiveBackground: AppColors.lightButtonDestructiveBackground,
    buttonDestructiveText: AppColors.lightButtonDestructiveText,
    buttonDestructiveIcon: AppColors.lightButtonDestructiveIcon,
    buttonInverseBackground: AppColors.lightButtonInverseBackground,
    buttonInverseText: AppColors.lightButtonInverseText,
    buttonInverseIcon: AppColors.lightButtonInverseIcon,
    buttonDisabledBackground: AppColors.lightButtonDisabledBackground,
    buttonDisabledText: AppColors.lightButtonDisabledText,
    buttonDisabledIcon: AppColors.lightButtonDisabledIcon,
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkSurfaceElevated,
    surfaceVariant: AppColors.darkSurfaceVariant,
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textDisabled: AppColors.darkTextDisabled,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.onPrimary,
    primaryText: AppColors.darkPrimaryText,
    primaryContainer: AppColors.darkPrimaryContainer,
    onPrimaryContainer: AppColors.darkOnPrimaryContainer,
    onError: AppColors.darkOnError,
    splash: AppColors.darkBackground,
    shadowKey: AppColors.darkShadowKey,
    shadowAmbient: AppColors.darkShadowAmbient,
    success: AppColors.darkSuccess,
    successBar: AppColors.darkSuccessBar,
    warning: AppColors.darkWarning,
    warningBar: AppColors.darkWarningBar,
    error: AppColors.darkError,
    creditDanger: AppColors.darkCreditDanger,
    progressTrack: AppColors.darkProgressTrack,
    walletCard: AppColors.darkWalletCard,
    walletInactiveCard: AppColors.darkWalletInactiveCard,
    walletInactiveTextPrimary: AppColors.darkWalletInactiveTextPrimary,
    walletInactiveTextSecondary: AppColors.darkWalletInactiveTextSecondary,
    walletInactiveIcon: AppColors.darkWalletInactiveIcon,
    walletInactiveTile: AppColors.darkWalletInactiveTile,
    walletInactiveBar: AppColors.darkWalletInactiveBar,
    walletInactivePillBackground: AppColors.darkWalletInactivePillBackground,
    walletInactivePillText: AppColors.darkWalletInactivePillText,
    walletDescriptionBackground: AppColors.darkWalletDescriptionBackground,
    info: AppColors.darkInfo,
    iconPrimary: AppColors.darkIconPrimary,
    iconSecondary: AppColors.darkIconSecondary,
    iconDisabled: AppColors.darkIconDisabled,
    iconBrand: AppColors.darkIconBrand,
    iconOnPrimary: AppColors.darkIconOnPrimary,
    iconOnPrimaryContainer: AppColors.darkIconOnPrimaryContainer,
    iconError: AppColors.darkIconError,
    iconOnError: AppColors.darkIconOnError,
    buttonFilledBackground: AppColors.darkButtonFilledBackground,
    buttonFilledText: AppColors.darkButtonFilledText,
    buttonFilledIcon: AppColors.darkButtonFilledIcon,
    buttonPrimaryBorder: AppColors.darkButtonPrimaryBorder,
    buttonOutlinedBackground: AppColors.darkButtonOutlinedBackground,
    buttonOutlinedText: AppColors.darkButtonOutlinedText,
    buttonOutlinedIcon: AppColors.darkButtonOutlinedIcon,
    buttonSecondaryBackground: AppColors.darkButtonSecondaryBackground,
    buttonSecondaryText: AppColors.darkButtonSecondaryText,
    buttonSecondaryIcon: AppColors.darkButtonSecondaryIcon,
    buttonSecondaryBorder: AppColors.darkButtonSecondaryBorder,
    buttonDestructiveBackground: AppColors.darkButtonDestructiveBackground,
    buttonDestructiveText: AppColors.darkButtonDestructiveText,
    buttonDestructiveIcon: AppColors.darkButtonDestructiveIcon,
    buttonInverseBackground: AppColors.darkButtonInverseBackground,
    buttonInverseText: AppColors.darkButtonInverseText,
    buttonInverseIcon: AppColors.darkButtonInverseIcon,
    buttonDisabledBackground: AppColors.darkButtonDisabledBackground,
    buttonDisabledText: AppColors.darkButtonDisabledText,
    buttonDisabledIcon: AppColors.darkButtonDisabledIcon,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceVariant,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? primary,
    Color? onPrimary,
    Color? primaryText,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? onError,
    Color? splash,
    Color? shadowKey,
    Color? shadowAmbient,
    Color? success,
    Color? successBar,
    Color? warning,
    Color? warningBar,
    Color? error,
    Color? creditDanger,
    Color? progressTrack,
    Color? walletCard,
    Color? walletInactiveCard,
    Color? walletInactiveTextPrimary,
    Color? walletInactiveTextSecondary,
    Color? walletInactiveIcon,
    Color? walletInactiveTile,
    Color? walletInactiveBar,
    Color? walletInactivePillBackground,
    Color? walletInactivePillText,
    Color? walletDescriptionBackground,
    Color? info,
    Color? iconPrimary,
    Color? iconSecondary,
    Color? iconDisabled,
    Color? iconBrand,
    Color? iconOnPrimary,
    Color? iconOnPrimaryContainer,
    Color? iconError,
    Color? iconOnError,
    Color? buttonFilledBackground,
    Color? buttonFilledText,
    Color? buttonFilledIcon,
    Color? buttonPrimaryBorder,
    Color? buttonOutlinedBackground,
    Color? buttonOutlinedText,
    Color? buttonOutlinedIcon,
    Color? buttonSecondaryBackground,
    Color? buttonSecondaryText,
    Color? buttonSecondaryIcon,
    Color? buttonSecondaryBorder,
    Color? buttonDestructiveBackground,
    Color? buttonDestructiveText,
    Color? buttonDestructiveIcon,
    Color? buttonInverseBackground,
    Color? buttonInverseText,
    Color? buttonInverseIcon,
    Color? buttonDisabledBackground,
    Color? buttonDisabledText,
    Color? buttonDisabledIcon,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    surfaceVariant: surfaceVariant ?? this.surfaceVariant,
    border: border ?? this.border,
    divider: divider ?? this.divider,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textDisabled: textDisabled ?? this.textDisabled,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    primaryText: primaryText ?? this.primaryText,
    primaryContainer: primaryContainer ?? this.primaryContainer,
    onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
    onError: onError ?? this.onError,
    splash: splash ?? this.splash,
    shadowKey: shadowKey ?? this.shadowKey,
    shadowAmbient: shadowAmbient ?? this.shadowAmbient,
    success: success ?? this.success,
    successBar: successBar ?? this.successBar,
    warning: warning ?? this.warning,
    warningBar: warningBar ?? this.warningBar,
    error: error ?? this.error,
    creditDanger: creditDanger ?? this.creditDanger,
    progressTrack: progressTrack ?? this.progressTrack,
    walletCard: walletCard ?? this.walletCard,
    walletInactiveCard: walletInactiveCard ?? this.walletInactiveCard,
    walletInactiveTextPrimary:
        walletInactiveTextPrimary ?? this.walletInactiveTextPrimary,
    walletInactiveTextSecondary:
        walletInactiveTextSecondary ?? this.walletInactiveTextSecondary,
    walletInactiveIcon: walletInactiveIcon ?? this.walletInactiveIcon,
    walletInactiveTile: walletInactiveTile ?? this.walletInactiveTile,
    walletInactiveBar: walletInactiveBar ?? this.walletInactiveBar,
    walletInactivePillBackground:
        walletInactivePillBackground ?? this.walletInactivePillBackground,
    walletInactivePillText:
        walletInactivePillText ?? this.walletInactivePillText,
    walletDescriptionBackground:
        walletDescriptionBackground ?? this.walletDescriptionBackground,
    info: info ?? this.info,
    iconPrimary: iconPrimary ?? this.iconPrimary,
    iconSecondary: iconSecondary ?? this.iconSecondary,
    iconDisabled: iconDisabled ?? this.iconDisabled,
    iconBrand: iconBrand ?? this.iconBrand,
    iconOnPrimary: iconOnPrimary ?? this.iconOnPrimary,
    iconOnPrimaryContainer:
        iconOnPrimaryContainer ?? this.iconOnPrimaryContainer,
    iconError: iconError ?? this.iconError,
    iconOnError: iconOnError ?? this.iconOnError,
    buttonFilledBackground:
        buttonFilledBackground ?? this.buttonFilledBackground,
    buttonFilledText: buttonFilledText ?? this.buttonFilledText,
    buttonFilledIcon: buttonFilledIcon ?? this.buttonFilledIcon,
    buttonPrimaryBorder: buttonPrimaryBorder ?? this.buttonPrimaryBorder,
    buttonOutlinedBackground:
        buttonOutlinedBackground ?? this.buttonOutlinedBackground,
    buttonOutlinedText: buttonOutlinedText ?? this.buttonOutlinedText,
    buttonOutlinedIcon: buttonOutlinedIcon ?? this.buttonOutlinedIcon,
    buttonSecondaryBackground:
        buttonSecondaryBackground ?? this.buttonSecondaryBackground,
    buttonSecondaryText: buttonSecondaryText ?? this.buttonSecondaryText,
    buttonSecondaryIcon: buttonSecondaryIcon ?? this.buttonSecondaryIcon,
    buttonSecondaryBorder: buttonSecondaryBorder ?? this.buttonSecondaryBorder,
    buttonDestructiveBackground:
        buttonDestructiveBackground ?? this.buttonDestructiveBackground,
    buttonDestructiveText: buttonDestructiveText ?? this.buttonDestructiveText,
    buttonDestructiveIcon: buttonDestructiveIcon ?? this.buttonDestructiveIcon,
    buttonInverseBackground:
        buttonInverseBackground ?? this.buttonInverseBackground,
    buttonInverseText: buttonInverseText ?? this.buttonInverseText,
    buttonInverseIcon: buttonInverseIcon ?? this.buttonInverseIcon,
    buttonDisabledBackground:
        buttonDisabledBackground ?? this.buttonDisabledBackground,
    buttonDisabledText: buttonDisabledText ?? this.buttonDisabledText,
    buttonDisabledIcon: buttonDisabledIcon ?? this.buttonDisabledIcon,
  );

  /// Palette switches instantly (only two fixed palettes exist), the rest of
  /// ThemeData still animates normally.
  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      other is AppPalette ? (t < 0.5 ? this : other) : this;
}
