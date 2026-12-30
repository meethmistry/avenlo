import 'package:flutter/material.dart';

import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

export 'package:avenlo/core/theme/color_options.dart'
    show ColorOption, colorHexOptions, colorOptions, pickUnused;

/// Stored category icon keys -> Material icons.
const Map<String, IconData> categoryIconOptions = <String, IconData>{
  'salary': Icons.work_outline_rounded,
  'business': Icons.storefront_outlined,
  'freelance': Icons.laptop_mac_outlined,
  'investment': Icons.trending_up_rounded,
  'rental': Icons.apartment_outlined,
  'gift': Icons.card_giftcard_outlined,
  'food': Icons.restaurant_outlined,
  'groceries': Icons.local_grocery_store_outlined,
  'coffee': Icons.local_cafe_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'clothing': Icons.checkroom_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'car': Icons.directions_car_outlined,
  'public_transport': Icons.directions_transit_outlined,
  'travel': Icons.flight_takeoff_rounded,
  'home': Icons.home_outlined,
  'rent': Icons.key_outlined,
  'bills': Icons.receipt_long_outlined,
  'mobile': Icons.smartphone_outlined,
  'health': Icons.medical_services_outlined,
  'education': Icons.school_outlined,
  'entertainment': Icons.movie_outlined,
  'personal_care': Icons.spa_outlined,
  'other': Icons.category_outlined,
};

/// Not in the picker any more, but saved categories must still show them.
const Map<String, IconData> legacyCategoryIcons = <String, IconData>{
  'restaurants': Icons.restaurant_outlined,
  'wallet': Icons.account_balance_wallet_outlined,
  'cash': Icons.payments_outlined,
  'bank': Icons.account_balance_outlined,
  'upi': Icons.qr_code_2_rounded,
  'card': Icons.credit_card_outlined,
  'savings': Icons.savings_outlined,
  'star': Icons.star_outline_rounded,
  'taxi': Icons.local_taxi_outlined,
};

IconData? categoryIconForKey(String? key) =>
    categoryIconOptions[key] ?? legacyCategoryIcons[key];

IconData categoryIconFor(Category category) =>
    categoryIconForKey(category.icon) ?? Icons.category_outlined;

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
