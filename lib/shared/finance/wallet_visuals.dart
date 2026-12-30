import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

export 'package:avenlo/core/theme/color_options.dart'
    show ColorOption, colorHexOptions, colorOptions, pickUnused;

extension WalletTypePresentation on WalletType {
  String get label => switch (this) {
    WalletType.cash => FinanceStrings.cash,
    WalletType.bank => FinanceStrings.bank,
    WalletType.upi => FinanceStrings.upi,
    WalletType.creditCard => FinanceStrings.creditCard,
    WalletType.debitCard => FinanceStrings.debitCard,
    WalletType.savings => FinanceStrings.savings,
    WalletType.investment => FinanceStrings.investment,
    WalletType.custom => FinanceStrings.custom,
  };

  IconData get icon => switch (this) {
    WalletType.cash => Icons.payments_outlined,
    WalletType.bank => Icons.account_balance_outlined,
    WalletType.upi => Icons.qr_code_2_rounded,
    WalletType.creditCard => Icons.credit_card_outlined,
    WalletType.debitCard => Icons.credit_card_rounded,
    WalletType.savings => Icons.savings_outlined,
    WalletType.investment => Icons.trending_up_rounded,
    WalletType.custom => Icons.account_balance_wallet_outlined,
  };

  String get defaultColorKey => colorToWalletHex(AppColors.chartAt(index));

  Color defaultColorFor({required bool isDark}) =>
      themedWalletColor(defaultColorKey, isDark: isDark) ??
      AppColors.chartAt(index);

  Color get defaultColor => AppColors.chartAt(index);
}

/// Stored icon keys -> Material icons for the optional wallet icon field.
const Map<String, IconData> walletIconOptions = <String, IconData>{
  'wallet': Icons.account_balance_wallet_outlined,
  'cash': Icons.payments_outlined,
  'bank': Icons.account_balance_outlined,
  'upi': Icons.qr_code_2_rounded,
  'card': Icons.credit_card_outlined,
  'savings': Icons.savings_outlined,
  'investment': Icons.trending_up_rounded,
  'business': Icons.business_center_outlined,
  'travel': Icons.flight_takeoff_rounded,
  'shopping': Icons.shopping_bag_outlined,
  'home': Icons.home_outlined,
  'star': Icons.star_outline_rounded,
  'food': Icons.restaurant_outlined,
  'car': Icons.directions_car_outlined,
  'health': Icons.medical_services_outlined,
  'education': Icons.school_outlined,
  'gift': Icons.card_giftcard_outlined,
  'emergency': Icons.shield_outlined,
};

/// Saved wallet color keys -> display colors for light and dark themes.
final Map<String, ({Color light, Color dark})> walletThemeColors =
    AppColors.walletDisplayColors;

Color? parseWalletColor(String? hex) {
  if (hex == null) return null;
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length != 6) return null;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return null;
  final red = (value >> 16) & 0xFF;
  final green = (value >> 8) & 0xFF;
  final blue = value & 0xFF;
  return AppColors.black.withValues(
    red: red / 255,
    green: green / 255,
    blue: blue / 255,
  );
}

String colorToWalletHex(Color color) {
  final value = color.toARGB32() & 0x00FFFFFF;
  return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Resolves a saved wallet color key to its display color for the current
/// theme. Unknown or legacy hex values keep their saved color.
Color? themedWalletColor(String? hex, {required bool isDark}) {
  final parsed = parseWalletColor(hex);
  if (parsed == null) return null;
  final variants = walletThemeColors[colorToWalletHex(parsed)];
  if (variants == null) return parsed;
  return isDark ? variants.dark : variants.light;
}

/// Compares saved and option hex values regardless of case or leading `#`.
bool sameWalletColor(String? a, String? b) {
  if (a == null || b == null) return a == b;
  final parsedA = parseWalletColor(a);
  final parsedB = parseWalletColor(b);
  if (parsedA != null && parsedB != null) {
    return colorToWalletHex(parsedA) == colorToWalletHex(parsedB);
  }
  return a.trim().toUpperCase() == b.trim().toUpperCase();
}

IconData walletIconFor(Wallet wallet) =>
    walletIconOptions[wallet.icon] ?? wallet.type.icon;

Color walletColorFor(Wallet wallet, {bool isDark = false}) {
  final key = wallet.color ?? wallet.type.defaultColorKey;
  return themedWalletColor(key, isDark: isDark) ??
      wallet.type.defaultColorFor(isDark: isDark);
}

/// Header gradient for the wallet details card.
///
/// The first color in each saved-color entry is only the key; the gradient
/// runs between the two mapped colors. Inactive wallets use the grey gradient.
({Color start, Color end}) walletGradientFor(
  Wallet wallet, {
  bool isDark = false,
  bool inactive = false,
}) {
  if (inactive) {
    return (
      start: AppColors.inactiveWalletGradientStart,
      end: AppColors.inactiveWalletGradientEnd,
    );
  }
  final parsed = parseWalletColor(wallet.color);
  final key = parsed != null
      ? colorToWalletHex(parsed)
      : (wallet.color == null ? wallet.type.defaultColorKey : wallet.color!);
  final mapped = AppColors.walletGradients[key.toUpperCase()];
  if (mapped != null) return mapped;
  final base =
      themedWalletColor(key, isDark: isDark) ??
      walletColorFor(wallet, isDark: isDark);
  return (
    start: base,
    end: Color.lerp(base, AppColors.black, AppPalette.alphaGradientShade)!,
  );
}

String formatWalletBalance(WalletBalance balance) =>
    formatMinorUnitsForCode(balance.balance, balance.currencyCode);

String formatWalletAmount(Wallet wallet, int minorUnits) =>
    formatMinorUnits(minorUnits, Currency.fromCode(wallet.currencyCode));

/// Details-screen amount format: keeps the shared compact format for large
/// values, omits decimals for whole amounts under 1,000 ("$500", "₹0") and
/// preserves real minor units such as "£500.50".
String formatWalletDetailAmount(Wallet wallet, int minorUnits) {
  final currency = Currency.fromCode(wallet.currencyCode);
  final scale = currency.decimalDigits == 0
      ? 1
      : _pow10(currency.decimalDigits);
  if (minorUnits % scale == 0) {
    final whole = minorUnits ~/ scale;
    if (whole.abs() < 1000) {
      final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(currency.symbol);
      final normalizedSymbol = needsSpace
          ? '${currency.symbol}\u00A0'
          : currency.symbol;
      return NumberFormat.currency(
        locale: currency.locale,
        symbol: normalizedSymbol,
        decimalDigits: 0,
      ).format(whole);
    }
  }
  return formatMinorUnits(minorUnits, currency);
}

int _pow10(int exponent) {
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= 10;
  }
  return result;
}

/// Formats a wallet amount without its currency symbol, for compact cards that
/// already show the currency code in their subtitle.
String formatWalletAmountPlain(Wallet wallet, int minorUnits) {
  final currency = Currency.fromCode(wallet.currencyCode);
  return formatMinorUnits(
    minorUnits,
    currency,
  ).replaceAll(currency.symbol, '').replaceAll('\u00A0', '').trim();
}

String formatBalanceAmount(int minorUnits, String currencyCode) =>
    formatMinorUnitsForCode(minorUnits, currencyCode);

/// Size for a wallet icon badge that matches the rendered height of a wallet
/// name + subtitle text block.
double walletBadgeSizeForSummary(
  TextStyle? titleStyle,
  TextStyle? subtitleStyle,
) {
  final titleHeight =
      (titleStyle?.fontSize ?? AppTextStyle.fontSizeS) *
      (titleStyle?.height ?? AppTextStyle.lineHeightLabel);
  final subtitleHeight =
      (subtitleStyle?.fontSize ?? AppTextStyle.fontSizeXS) *
      (subtitleStyle?.height ?? AppTextStyle.lineHeightLabel);
  return titleHeight + subtitleHeight;
}

class WalletIconBadge extends StatelessWidget {
  const WalletIconBadge({
    super.key,
    required this.wallet,
    this.size,
    this.circle = false,
  });

  final Wallet wallet;
  final double? size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final color = walletColorFor(wallet, isDark: context.colors.isDark);
    return AppIconBadge(
      icon: walletIconFor(wallet),
      color: color,
      background: context.colors.badgeTint(color),
      size: size,
      circle: circle,
      borderRadius: AppDim.rL,
    );
  }
}

/// Wallet type chip tinted with the wallet's own icon color.
Widget walletTypeChip(BuildContext context, Wallet wallet) {
  final color = walletColorFor(wallet, isDark: context.colors.isDark);
  return _WalletChip(
    label: wallet.type.label,
    foreground: color,
    background: context.colors.tint(color),
  );
}

/// Currency code chip shown in wallet card subtitle rows.
Widget walletCurrencyChip(BuildContext context, Wallet wallet) {
  final c = context.colors;
  return _WalletChip(
    label: wallet.currencyCode,
    foreground: c.primaryText,
    background: c.primaryContainer,
  );
}

Widget walletStatusChip(BuildContext context, {required bool isActive}) {
  final c = context.colors;
  return _WalletChip(
    label: isActive ? FinanceStrings.active : FinanceStrings.inactive,
    foreground: isActive ? c.success : c.textSecondary,
    background: isActive ? c.successBg : c.surfaceVariant,
  );
}

/// Whether the wallet is counted in the total balance.
///
/// Included wallets use the blue info tint; excluded wallets use the neutral
/// surface variant so they read as inactive for totals.
Widget walletInclusionChip(BuildContext context, {required bool included}) {
  final c = context.colors;
  return _WalletChip(
    label: included
        ? FinanceStrings.filterIncluded
        : FinanceStrings.filterExcluded,
    foreground: included ? c.info : c.textSecondary,
    background: included ? c.infoBg : c.surfaceVariant,
  );
}

class _WalletChip extends StatelessWidget {
  const _WalletChip({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: AppDim.statusChipHeight),
      padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDim.rFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppDim.xs15,
            height: AppDim.xs15,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          AppGap.hXS15,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.captionLabel.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wallet-scoped card with `rM` corners, optional thin border and no heavy
/// shadow unless a caller supplies one.
class WalletCard extends StatelessWidget {
  const WalletCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.border,
    this.boxShadow,
    this.onTap,
    this.clipBehavior = Clip.none,
    this.borderless = false,
    this.borderRadiusGeometry,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final BoxBorder? border;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;
  final Clip clipBehavior;

  /// Omits the default soft border while ignoring [border].
  final bool borderless;

  /// Optional radius override; defaults to [AppDim.rM].
  final BorderRadius? borderRadiusGeometry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: padding,
      color: color,
      borderRadiusGeometry:
          borderRadiusGeometry ?? BorderRadius.circular(AppDim.rM),
      border: borderless
          ? null
          : border ?? Border.all(color: c.border, width: AppDim.borderWidth),
      boxShadow: boxShadow ?? const <BoxShadow>[],
      onTap: onTap,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}
