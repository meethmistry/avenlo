import 'package:flutter/material.dart';

import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

/// Extra category icons that are not part of the wallet icon set.
///
/// Wallet icon keys stay untouched; the category picker shows the combined
/// [categoryIconOptions] map.
const Map<String, IconData> categoryExtraIconOptions = <String, IconData>{
  'restaurants': Icons.restaurant_outlined,
  'groceries': Icons.local_grocery_store_outlined,
  'coffee': Icons.local_cafe_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'public_transport': Icons.directions_transit_outlined,
  'taxi': Icons.local_taxi_outlined,
  'bills': Icons.receipt_long_outlined,
  'entertainment': Icons.movie_outlined,
  'personal_care': Icons.spa_outlined,
  'other': Icons.category_outlined,
  'salary': Icons.work_outline_rounded,
  'freelance': Icons.laptop_mac_outlined,
  'rental': Icons.apartment_outlined,
};

/// Stored category icon keys -> Material icons.
///
/// Reuses the wallet icons and adds the category-specific icons above without
/// modifying the wallet picker's option list.
const Map<String, IconData> categoryIconOptions = <String, IconData>{
  ...walletIconOptions,
  ...categoryExtraIconOptions,
};

IconData categoryIconFor(Category category) =>
    categoryIconOptions[category.icon] ?? Icons.category_outlined;

String categoryDefaultColorKey(CategoryType type) =>
    type == CategoryType.income ? '#16A34A' : '#F59E0B';

Color categoryColorFor(Category category, {bool isDark = false}) {
  final parsed = parseWalletColor(category.color);
  final key = parsed != null
      ? colorToWalletHex(parsed)
      : (category.color ?? categoryDefaultColorKey(category.type));
  return themedWalletColor(key, isDark: isDark) ??
      parseWalletColor(key) ??
      AppColors.chartAt(category.type.index);
}

/// Header gradient for the category details card. Inactive categories use the
/// shared grey inactive gradient.
({Color start, Color end}) categoryGradientFor(
  Category category, {
  bool isDark = false,
  bool inactive = false,
}) {
  if (inactive) {
    return (
      start: AppColors.inactiveWalletGradientStart,
      end: AppColors.inactiveWalletGradientEnd,
    );
  }
  final parsed = parseWalletColor(category.color);
  final key = parsed != null
      ? colorToWalletHex(parsed)
      : (category.color ?? categoryDefaultColorKey(category.type));
  final mapped = AppColors.walletGradients[key.toUpperCase()];
  if (mapped != null) return mapped;
  final base = categoryColorFor(category, isDark: isDark);
  return (
    start: base,
    end: Color.lerp(base, AppColors.black, AppPalette.alphaGradientShade)!,
  );
}
