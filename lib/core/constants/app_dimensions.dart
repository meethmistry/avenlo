import '../utils/app_size.dart';

/// Spacing, radius, icon and reusable component sizes (scaled for the device).
///
/// Prefer reusable size scales (`small*`, `medium*`, `large*`) over
/// screen- or widget-specific names so the same token can be shared across
/// multiple places.
abstract class AppDim {
  // Spacing (use for padding AND gaps)
  static double get xxs => AppSize.w(2);
  static double get xs => AppSize.w(4);

  /// 1.5× the extra-small spacing (6 design px).
  static double get xs15 => AppSize.w(6);
  static double get s => AppSize.w(8);
  static double get m => AppSize.w(16);
  static double get l => AppSize.w(24);
  static double get xl => AppSize.w(32);
  static double get xxl => AppSize.w(48);

  /// Explicit intermediate spacing steps (10, 12 and 20 design px).
  static double get spacing10 => AppSize.w(10);
  static double get spacing12 => AppSize.w(12);
  static double get spacing20 => AppSize.w(20);

  // Stroke widths (fixed, no scaling needed)
  static const double borderWidth = 1;
  static const double softBorderWidth = 1.2;
  static const double emphasisBorderWidth = 1.5;
  static const double spinnerStrokeWidth = borderWidth * 2;

  // Shadows
  static double get shadowBlur => AppSize.w(32);
  static double get shadowOffset => AppSize.h(16);
  static double get shadowKeyBlur => AppSize.w(2);
  static double get shadowKeyOffset => AppSize.h(1);
  static double get shadowAmbientBlur => AppSize.w(24);
  static double get shadowAmbientSpread => -AppSize.w(4);
  static double get shadowAmbientOffset => AppSize.h(8);

  // Radius (fixed, no scaling needed)
  static const double rS = 8;
  static const double rM = 12;
  static const double rL = 16;
  static const double rXL = 24;
  static const double rFull = 999;

  // Icon sizes
  static double get miniIconSize => AppSize.w(13);
  static double get smallIconSize => AppSize.w(18);
  static double get compactIconSize => AppSize.w(20);
  static double get mediumIconSize => AppSize.w(24);
  static double get largeIconSize => AppSize.w(32);
  static double get extraLargeIconSize => AppSize.w(48);

  /// Wallet list card header icon tile (44 x 44).
  static double get cardIconSize => AppSize.w(44);

  /// Wallet details quick action circle/button (46 px).
  static double get walletActionCircleSize => AppSize.w(46);
  static double get walletActionButtonHeight => AppSize.h(46);

  /// Gap between the header pills and the quick actions inside the gradient.
  static double get walletActionsTopGap => AppSize.h(14);

  /// Decorative white circle in the top-right of the details gradient card.
  static double get walletHeaderCircleSize => AppSize.w(200);

  /// Financial summary split bar and tiles.
  static double get summaryTileIconSize => AppSize.w(34);
  static double get summaryTilePadding => AppSize.h(10);
  static double get summaryBarGap => AppSize.w(3);

  // Logo sizes
  static double get smallLogoSize => AppSize.w(48);
  static double get extraLargeLogoSize => AppSize.w(140);

  // Badge sizes
  static double get smallBadgeSize => AppSize.w(28);
  static double get mediumBadgeSize => AppSize.w(32);
  static double get largeBadgeSize => AppSize.w(36);
  static double get extraLargeBadgeSize => AppSize.w(40);
  static const double badgeGlyphRatio = 0.5;
  static const double badgePaddingRatio = 0.2;

  // Button and control sizes
  static double get smallButtonHeight => AppSize.h(40);
  static double get mediumButtonHeight => AppSize.h(44);
  static double get largeButtonHeight => AppSize.h(48);
  static double get smallIconButtonSize => AppSize.w(32);
  static double get mediumIconButtonSize => AppSize.w(36);
  static double get chipHeight => AppSize.h(34);
  static double get chipHorizontalPadding => AppSize.w(12);
  static double get statusChipHeight => AppSize.h(26);
  static double get cardGap => AppSize.w(12);

  // Input sizes
  static double get inputHeight => AppSize.h(52);
  static double get inputVerticalPadding => AppSize.h(14);
  static double get inputHorizontalPadding => AppSize.w(16);
  static double get inputIconSlot => AppSize.w(44);

  // Navigation sizes
  static double get navBarHeight => AppSize.h(60);
  static const double navIndicatorHeight = 3;
  static double get navIndicatorInset => AppSize.w(14);
  static double get navIndicatorMinWidth => AppSize.w(12);

  // Shared layout and component metrics
  static double get appBarHeight => AppSize.h(52);
  static double get expandedAppBarHeight => AppSize.h(76);
  static const double menuMinWidth = 112;
  static double get labelColumnWidth => AppSize.w(120);
  static double get compactLabelMaxWidth => AppSize.w(84);
  static double get compactAmountMaxWidth => AppSize.w(110);
  static double get listRowVerticalPadding => AppSize.h(14);
  static double get listRowContentGap => AppSize.w(12);
  static double get activeIndicatorWidth => AppSize.w(28);
  static double get progressBarHeight => AppSize.h(8);
  static double get walletDetailBarHeight => AppSize.h(6);
  static double get walletDescriptionPadding => AppSize.w(10);
  static double get previewHeight => AppSize.h(84);
  static double get previewHeaderHeight => AppSize.h(22);
  static double get previewLineWidth => AppSize.w(28);
  static const double snackBarElevation = 6;
  static const double overlayElevation = 3;

  /// Currency badge in the wallet currencies dialog (44 px).
  static double get currencyOptionBadgeSize => AppSize.w(44);

  /// Wallet summary footer currency coin overlap ratio.
  static const double currencyCoinOverlapRatio = 0.68;
  static const double currencyCoinBorderWidth = 2;
  static const double currencyCoinLightLuminance = 0.55;

  // Layout caps and responsive ratios
  static const double maxContentWidth = 420;
  static const double dialogMinHeight = 400;
  static const double dialogMaxHeight = 620;
  static const double dialogHeightPercent = 86;
  static const double pickerHeightPercent = 72;
  static const double sheetHeightPercent = 80;
  static const double overlayWidthPercent = 95;
  static const double overlaySideInsetPercent = 2.5;
  static const double compactWidthBreakpoint = 360;
  static const double compactActivityWidthBreakpoint = 300;
  static const double largeTextScaleThreshold = 1.3;
  static const double compactAmountMaxWidthRatio = 0.34;
  static const double trailingMaxWidthRatio = 0.36;
  static const double primaryAmountMaxWidthRatio = 0.45;
  static const double previewSplitRatio = 0.5;
  static const double previewLineWidthFactor = 0.75;
  static const double textScaleMin = 0.9;
  static const double textScaleMax = 1.2;
  static const double textScaleCompactMin = 0.85;
  static const double textScaleCompactMax = 1.1;
}
