import 'package:flutter/material.dart';

/// RAW color values only. In UI use `context.colors.xxx` (AppPalette).
/// Premium indigo-violet brand with light and dark surfaces, plus status/chart
/// colors kept in one place.
abstract class AppColors {
  // ---------- Shared ----------
  static const transparent = Color(0x00000000);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  // ---------- Brand ----------
  static const primary = Color(0xFF6254E8);
  static const onPrimary = Color(0xFFFFFFFF);
  static const gradientStart = Color(0xFF6254E8);
  static const gradientEnd = Color(0xFF4338B8);
  static const onGradientMuted = Color(0xFFF0EEFF);

  // ---------- Light ----------
  static const lightBackground = Color(0xFFF6F6FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFFFFFFF);
  static const lightSurfaceVariant = Color(0xFFEEEEF6);
  static const lightBorder = Color(0xFFE2E2EC);
  static const lightDivider = Color(0xFFECECF3);
  static const lightTextPrimary = Color(0xFF12121A);
  static const lightTextSecondary = Color(0xFF5B5B6B);
  static const lightTextDisabled = Color(0xFFA3A3B2);
  static const lightPrimaryText = Color(0xFF6254E8);
  static const lightPrimaryContainer = Color(0xFFECEAFD);
  static const lightOnPrimaryContainer = Color(0xFF2E2390);
  static const lightShadowKey = Color(0x0F1B1748);
  static const lightShadowAmbient = Color(0x141B1748);
  static const lightOnError = Color(0xFFFFFFFF);

  // ---------- Dark ----------
  static const darkBackground = Color(0xFF000000);
  static const darkSurface = Color(0xFF141417);
  static const darkSurfaceElevated = Color(0xFF1C1C21);
  static const darkSurfaceVariant = Color(0xFF2A2A33);
  static const darkBorder = Color(0xFF2C2C34);
  static const darkDivider = Color(0xFF222228);
  static const darkTextPrimary = Color(0xFFF5F5F7);
  static const darkTextSecondary = Color(0xFFA1A1AE);
  static const darkTextDisabled = Color(0xFF5E5E6B);
  static const darkPrimaryText = Color(0xFFA59BFF);
  static const darkPrimaryContainer = Color(0xFF221D4D);
  static const darkOnPrimaryContainer = Color(0xFFDAD6FF);
  static const darkShadowKey = Color(0x66000000);
  static const darkShadowAmbient = Color(0x80000000);
  static const darkOnError = Color(0xFF000000);

  // ---------- Status (light / dark variants for contrast) ----------
  static const lightSuccess = Color(0xFF047857);
  static const lightSuccessBar = Color(0xFF059669);
  static const lightError = Color(0xFFE11D48);
  static const lightInfo = Color(0xFF0369A1);

  static const darkSuccess = Color(0xFF34D399);
  static const darkSuccessBar = darkSuccess;
  static const darkError = Color(0xFFFB7185);
  static const darkInfo = Color(0xFF38BDF8);

  // Text/icons and bar fills use slightly different tones in light theme for
  // readability; dark theme shares the same high-contrast tone for both.
  static const lightWarning = Color(0xFFC2410C);
  static const lightWarningBar = Color(0xFFEA580C);
  static const darkWarning = Color(0xFFFBBF24);
  static const darkWarningBar = darkWarning;

  // ---------- Wallet details (shared by light and dark) ----------
  /// Content color for the white action button used to activate a wallet.
  static const walletActivateForeground = Color(0xFF374151);

  /// Summary transfers-out has its own dark variant; the warning token above is
  /// shared with wallet cards and must stay unchanged.
  static const lightSummaryTransferOut = lightWarningBar;
  static const darkSummaryTransferOut = Color(0xFFFB923C);
  static const darkFinancialTile = darkDivider;
  static const lightCreditDanger = lightError;
  static const darkCreditDanger = darkError;

  // ---------- Progress tracks (light / dark) ----------
  static const lightProgressTrack = Color(0xFFEEEEF6);
  static const darkProgressTrack = Color(0xFF2C2C34);

  // ---------- Wallet cards (light / dark) ----------
  static const lightWalletCard = Color(0xFFFFFFFF);
  static const darkWalletCard = Color(0xFF17171B);

  // Inactive wallet cards share the active card surface and normal text
  // colors; only the icon, tile, bar and used-credit label turn grey.
  static const lightWalletInactiveCard = lightWalletCard;
  static const darkWalletInactiveCard = darkWalletCard;
  static const lightWalletInactiveTextPrimary = lightTextPrimary;
  static const darkWalletInactiveTextPrimary = darkTextPrimary;
  static const lightWalletInactiveTextSecondary = lightTextSecondary;
  static const darkWalletInactiveTextSecondary = darkTextSecondary;
  static const lightWalletInactiveIcon = Color(0xFF7C7C8A);
  static const darkWalletInactiveIcon = Color(0xFF8B8B97);
  static const lightWalletInactiveTile = Color(0xFFEEEEF6);
  static const darkWalletInactiveTile = Color(0xFF26262D);
  static const lightWalletInactiveBar = Color(0xFFB4B4C2);
  static const darkWalletInactiveBar = Color(0xFF5C5C69);
  static const lightWalletInactivePillBackground = Color(0xFFE4E4EC);
  static const darkWalletInactivePillBackground = Color(0xFF33333D);
  static const lightWalletInactivePillText = Color(0xFF45454F);
  static const darkWalletInactivePillText = Color(0xFFD6D6E0);

  // ---------- Wallet display colors (light / dark) ----------
  // Saved wallet hex values never change; only the shade shown on screen is
  // resolved by the active theme. Amber keeps its own constant so warning
  // token changes never affect the wallet color.
  static const amberWallet = Color(0xFFD97706);
  static const Map<String, ({Color light, Color dark})> walletDisplayColors = {
    '#6254E8': (light: Color(0xFF6254E8), dark: Color(0xFF9B8CFF)), // Indigo
    '#16A34A': (light: Color(0xFF16A34A), dark: Color(0xFF4ADE80)), // Green
    '#F59E0B': (light: amberWallet, dark: Color(0xFFFBBF24)), // Amber
    '#EF4444': (light: Color(0xFFEF4444), dark: Color(0xFFF87171)), // Red
    '#0EA5E9': (light: Color(0xFF0284C7), dark: Color(0xFF38BDF8)), // Sky
    '#14B8A6': (light: Color(0xFF0D9488), dark: Color(0xFF2DD4BF)), // Teal
    '#EC4899': (light: Color(0xFFEC4899), dark: Color(0xFFF472B6)), // Pink
    '#64748B': (light: Color(0xFF64748B), dark: Color(0xFF94A3B8)), // Slate
    '#3B82F6': (light: Color(0xFF2563EB), dark: Color(0xFF60A5FA)), // Blue
    '#A855F7': (light: Color(0xFF9333EA), dark: Color(0xFFC084FC)), // Purple
    '#84CC16': (light: Color(0xFF4D7C0F), dark: Color(0xFFA3E635)), // Olive
    '#A1714F': (light: Color(0xFF8D5A3B), dark: Color(0xFFD6A37E)), // Brown
  };

  // ---------- Wallet details (light / dark) ----------
  // Saved wallet color key -> gradient start/end for the details header.
  static const Map<String, ({Color start, Color end})> walletGradients = {
    '#6254E8': (start: Color(0xFF6254E8), end: Color(0xFF4A3DC0)), // Indigo
    '#16A34A': (start: Color(0xFF15803D), end: Color(0xFF166534)), // Green
    '#F59E0B': (start: Color(0xFFC2410C), end: Color(0xFF9A3412)), // Amber
    '#EF4444': (start: Color(0xFFDC2626), end: Color(0xFFB91C1C)), // Red
    '#0EA5E9': (start: Color(0xFF0369A1), end: Color(0xFF075985)), // Sky
    '#14B8A6': (start: Color(0xFF0F766E), end: Color(0xFF115E59)), // Teal
    '#EC4899': (start: Color(0xFFDB2777), end: Color(0xFFBE185D)), // Pink
    '#64748B': (start: Color(0xFF475569), end: Color(0xFF334155)), // Slate
    '#3B82F6': (start: Color(0xFF2563EB), end: Color(0xFF1D4ED8)), // Blue
    '#A855F7': (start: Color(0xFF9333EA), end: Color(0xFF7E22CE)), // Purple
    '#84CC16': (start: Color(0xFF4D7C0F), end: Color(0xFF3F6212)), // Olive
    '#A1714F': (start: Color(0xFF8D5A3B), end: Color(0xFF6B4226)), // Brown
  };
  static const inactiveWalletGradientStart = Color(0xFF6E6E7E);
  static const inactiveWalletGradientEnd = Color(0xFF55555F);

  static const lightWalletDescriptionBackground = Color(0xFFF6F6FB);
  static const darkWalletDescriptionBackground = Color(0xFF222228);

  // ---------- Icons (light / dark variants for contrast) ----------
  static const lightIconPrimary = Color(0xFF000000);
  static const darkIconPrimary = Color(0xFFFFFFFF);
  static const lightIconSecondary = lightTextSecondary;
  static const darkIconSecondary = darkTextSecondary;
  static const lightIconDisabled = lightTextDisabled;
  static const darkIconDisabled = darkTextDisabled;
  static const lightIconBrand = lightPrimaryText;
  static const darkIconBrand = darkPrimaryText;
  static const lightIconOnPrimary = onPrimary;
  static const darkIconOnPrimary = onPrimary;
  static const lightIconOnPrimaryContainer = lightOnPrimaryContainer;
  static const darkIconOnPrimaryContainer = darkOnPrimaryContainer;
  static const lightIconError = lightError;
  static const darkIconError = darkError;
  static const lightIconOnError = lightOnError;
  static const darkIconOnError = darkOnError;

  // ---------- Buttons (light / dark semantic roles) ----------
  static const lightButtonFilledBackground = primary;
  static const lightButtonFilledText = onPrimary;
  static const lightButtonFilledIcon = lightIconOnPrimary;
  static const lightButtonPrimaryBorder = primary;

  static const darkButtonFilledBackground = primary;
  static const darkButtonFilledText = onPrimary;
  static const darkButtonFilledIcon = darkIconOnPrimary;
  static const darkButtonPrimaryBorder = primary;

  static const lightButtonOutlinedBackground = lightPrimaryContainer;
  static const lightButtonOutlinedText = lightOnPrimaryContainer;
  static const lightButtonOutlinedIcon = lightIconOnPrimaryContainer;

  static const darkButtonOutlinedBackground = Color(0xFF3A318C);
  static const darkButtonOutlinedText = darkOnPrimaryContainer;
  static const darkButtonOutlinedIcon = darkIconOnPrimaryContainer;

  // Secondary buttons use a soft brand-tinted fill with deep indigo content so
  // they stay clearly visible against the light background and pair with the
  // primary indigo buttons instead of washing out.
  static const lightButtonSecondaryBackground = Color(0xFFE3DFFC);
  static const lightButtonSecondaryText = Color(0xFF2E2390);
  static const lightButtonSecondaryIcon = Color(0xFF4A3FD1);
  static const lightButtonSecondaryBorder = lightButtonPrimaryBorder;

  static const darkButtonSecondaryBackground = Color(0xFF2A2455);
  static const darkButtonSecondaryText = Color(0xFFDAD6FF);
  static const darkButtonSecondaryIcon = Color(0xFFC9C2FF);
  static const darkButtonSecondaryBorder = darkButtonPrimaryBorder;

  static const lightButtonDestructiveBackground = lightError;
  static const lightButtonDestructiveText = lightOnError;
  static const lightButtonDestructiveIcon = lightIconOnError;

  static const darkButtonDestructiveBackground = darkError;
  static const darkButtonDestructiveText = darkOnError;
  static const darkButtonDestructiveIcon = darkIconOnError;

  static const lightButtonInverseBackground = onPrimary;
  static const lightButtonInverseText = primary;
  static const lightButtonInverseIcon = primary;

  static const darkButtonInverseBackground = onPrimary;
  static const darkButtonInverseText = primary;
  static const darkButtonInverseIcon = primary;

  static const lightButtonDisabledBackground = Color(0x8CEEEEF6);
  static const lightButtonDisabledText = lightTextDisabled;
  static const lightButtonDisabledIcon = lightIconDisabled;

  static const darkButtonDisabledBackground = Color(0x8C232329);
  static const darkButtonDisabledText = darkTextDisabled;
  static const darkButtonDisabledIcon = darkIconDisabled;

  // ---------- Charts / labels / category tags (same in both themes) ----------
  static const chart = <Color>[
    Color(0xFF6254E8), // indigo
    Color(0xFF16A34A), // green
    Color(0xFFF59E0B), // amber
    Color(0xFFEF4444), // red
    Color(0xFF0EA5E9), // sky
    Color(0xFF14B8A6), // teal
    Color(0xFFEC4899), // pink
    Color(0xFF64748B), // slate
    Color(0xFF3B82F6), // blue
    Color(0xFFA855F7), // purple
    Color(0xFF84CC16), // olive
    Color(0xFFA1714F), // brown
  ];

  /// Safe for any index: AppColors.chartAt(category.index)
  static Color chartAt(int i) => chart[i % chart.length];
}
