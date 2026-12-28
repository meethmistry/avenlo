import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/app_size.dart';

/// Font sizes only — NO colors and NO component names. Colors come from the
/// theme, so the same size token works in light and dark.
///
/// Scale:
///  xxs  = 12   xs = 14   s = 16   m = 18
///  l    = 20   xl = 24   xxl = 30   xxxl = 36
abstract class AppTextStyle {
  /// Android's platform default is Roboto, which is also what [ThemeData]
  /// uses for the Material text theme. Naming it explicitly keeps text styles
  /// used directly by widgets (outside the theme merge) on that same font.
  static String? get _fontFamily =>
      defaultTargetPlatform == TargetPlatform.android ? 'Roboto' : null;

  // Line-height multipliers (named so inline overrides use the same scale).
  static const double lineHeightNone = 1;
  static const double lineHeightTight = 1.1;
  static const double lineHeightCompact = 1.2;
  static const double lineHeightSnug = 1.25;
  static const double lineHeightLabel = 1.3;
  static const double lineHeightFormError = 1.35;
  static const double lineHeightBase = 1.4;
  static const double lineHeightBody = 1.45;
  static const double lineHeightRelaxed = 1.5;

  // Font-weight tokens for inline copyWith overrides.
  static const FontWeight weightRegular = FontWeight.w400;
  static const FontWeight weightMedium = FontWeight.w500;
  static const FontWeight weightSemiBold = FontWeight.w600;
  static const FontWeight weightBold = FontWeight.w700;
  static const FontWeight weightExtraBold = FontWeight.w800;

  /// Dense micro-label size (11px) used on compact action tiles.
  static double get fontSizeMicro => AppSize.sp(11);

  /// Base size for the `xxs` token (12px).
  static double get fontSizeXXS => AppSize.sp(12);

  /// Base size for the `xs` token (14px).
  static double get fontSizeXS => AppSize.sp(14);

  /// Dense secondary size (15px) used on summary tiles.
  static double get fontSizeMeta => AppSize.sp(15);

  /// Base size for the `s` token (16px).
  static double get fontSizeS => AppSize.sp(16);

  static TextStyle get xxs => TextStyle(
    fontFamily: _fontFamily,
    fontSize: fontSizeXXS,
    fontWeight: weightRegular,
    height: lineHeightBase,
  );
  static TextStyle get xs => TextStyle(
    fontFamily: _fontFamily,
    fontSize: fontSizeXS,
    fontWeight: weightRegular,
    height: lineHeightBase,
  );
  static TextStyle get s => TextStyle(
    fontFamily: _fontFamily,
    fontSize: fontSizeS,
    fontWeight: weightRegular,
    height: lineHeightBody,
  );
  static TextStyle get m => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(18),
    fontWeight: weightMedium,
    height: lineHeightBase,
  );
  static TextStyle get l => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(20),
    fontWeight: weightSemiBold,
    height: lineHeightLabel,
  );
  static TextStyle get xl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(24),
    fontWeight: weightSemiBold,
    height: lineHeightSnug,
    letterSpacing: -0.3,
  );
  static TextStyle get xxl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(30),
    fontWeight: weightBold,
    height: lineHeightCompact,
    letterSpacing: -0.4,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle get xxxl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(36),
    fontWeight: weightBold,
    height: lineHeightCompact,
    letterSpacing: -0.5,
  );

  // ---------- Semantic styles ----------
  /// Uppercase section / group heading (12px, semibold, wide tracking).
  static TextStyle get sectionLabel => xxs.copyWith(
    fontWeight: weightSemiBold,
    height: lineHeightCompact,
    letterSpacing: 0.8,
  );

  /// Default body copy with roomier line height (16px).
  static TextStyle get bodyLarge => s.copyWith(height: lineHeightRelaxed);

  /// Compact supporting copy (13px).
  static TextStyle get bodyCompact =>
      xs.copyWith(fontSize: AppSize.sp(13), height: lineHeightBase);

  /// Small caption / navigation label (12px, semibold, tracked).
  static TextStyle get captionLabel => xxs.copyWith(
    fontWeight: weightSemiBold,
    height: lineHeightCompact,
    letterSpacing: 0.4,
  );

  /// Compact label above or beside a value (14px, semibold).
  static TextStyle get fieldLabel => xs.copyWith(fontWeight: weightSemiBold);

  /// Emphasized body text for labels and titles (16px, semibold).
  static TextStyle get bodyStrong => s.copyWith(fontWeight: weightSemiBold);
  static TextStyle get headerStrong => m.copyWith(fontWeight: weightSemiBold);

  /// Button label (16px, semibold, compact line height).
  static TextStyle get buttonLabel =>
      s.copyWith(fontWeight: weightSemiBold, height: lineHeightCompact);

  /// Large monetary amount (24px, bold, tabular digits).
  static TextStyle get numericAmount => xl.copyWith(
    fontWeight: weightBold,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Medium monetary amount (18px, bold, tabular digits).
  static TextStyle get amountMedium => m.copyWith(
    fontWeight: weightBold,
    letterSpacing: -0.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Compact monetary amount (16px, bold, tabular digits).
  static TextStyle get amountSmall => s.copyWith(
    fontWeight: weightBold,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Uppercase-like filter group caption (14px, bold, slightly tracked).
  static TextStyle get filterGroupLabel =>
      xs.copyWith(fontWeight: weightBold, letterSpacing: 0.2);

  /// Inline field validation text (12px, medium, compact line height).
  static TextStyle get fieldError => xxs.copyWith(
    fontWeight: weightMedium,
    letterSpacing: 0,
    height: lineHeightLabel,
  );

  /// Form-level error banner text (14px, medium, compact line height).
  static TextStyle get formError =>
      xs.copyWith(fontWeight: weightMedium, height: lineHeightFormError);

  /// Small count badge label (12px, bold, tight).
  static TextStyle get countBadge => xxs.copyWith(
    fontWeight: weightBold,
    height: lineHeightNone,
    letterSpacing: 0,
  );

  /// Bottom navigation label (12px, semibold, tight).
  static TextStyle get navBarLabel => xxs.copyWith(
    fontWeight: weightSemiBold,
    letterSpacing: 0,
    height: lineHeightTight,
  );

  /// Strong caption (12px, bold).
  static TextStyle get captionStrong => xxs.copyWith(fontWeight: weightBold);

  /// Compact bold caption (12px, bold, tight).
  static TextStyle get compactCaption =>
      xxs.copyWith(fontWeight: weightBold, height: lineHeightTight);

  /// Compact bold amount (14px, bold, tight).
  static TextStyle get compactAmount =>
      xs.copyWith(fontWeight: weightBold, height: lineHeightCompact);
}
