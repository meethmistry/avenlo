import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/utils/id_generator.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';

class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.sortOrder,
    this.parentId,
  });

  final String id;
  final String name;
  final CategoryType type;
  final String icon;
  final String color;
  final int sortOrder;
  final String? parentId;
}

/// Fixed default categories inserted once by the schema version 3 migration.
///
/// IDs are valid UUID v4 values, colors use the wallet hex format and icons
/// use keys from [categoryIconOptions].
abstract class DefaultCategories {
  // Expense main categories.
  static const String foodAndDiningId =
      'e0000000-0000-4000-8000-000000000001';
  static const String transportationId =
      'e0000000-0000-4000-8000-000000000002';
  static const String shoppingId = 'e0000000-0000-4000-8000-000000000003';
  static const String billsAndUtilitiesId =
      'e0000000-0000-4000-8000-000000000004';
  static const String healthcareId = 'e0000000-0000-4000-8000-000000000005';
  static const String educationId = 'e0000000-0000-4000-8000-000000000006';
  static const String entertainmentId =
      'e0000000-0000-4000-8000-000000000007';
  static const String travelId = 'e0000000-0000-4000-8000-000000000008';
  static const String housingId = 'e0000000-0000-4000-8000-000000000009';
  static const String personalCareId = 'e0000000-0000-4000-8000-000000000010';
  static const String otherExpensesId =
      'e0000000-0000-4000-8000-000000000011';

  // Expense subcategories.
  static const String restaurantsId = 'e1000000-0000-4000-8000-000000000001';
  static const String groceriesId = 'e1000000-0000-4000-8000-000000000002';
  static const String coffeeId = 'e1000000-0000-4000-8000-000000000003';
  static const String fuelId = 'e1000000-0000-4000-8000-000000000004';
  static const String publicTransportId =
      'e1000000-0000-4000-8000-000000000005';
  static const String taxiId = 'e1000000-0000-4000-8000-000000000006';

  // Income main categories.
  static const String salaryId = 'c0000000-0000-4000-8000-000000000001';
  static const String businessId = 'c0000000-0000-4000-8000-000000000002';
  static const String freelanceId = 'c0000000-0000-4000-8000-000000000003';
  static const String investmentId = 'c0000000-0000-4000-8000-000000000004';
  static const String rentalIncomeId = 'c0000000-0000-4000-8000-000000000005';
  static const String giftsId = 'c0000000-0000-4000-8000-000000000006';
  static const String otherIncomeId = 'c0000000-0000-4000-8000-000000000007';

  static const List<DefaultCategorySeed> all = <DefaultCategorySeed>[
    // Expense — Food & Dining
    DefaultCategorySeed(
      id: foodAndDiningId,
      name: 'Food & Dining',
      type: CategoryType.expense,
      icon: 'food',
      color: '#F59E0B',
      sortOrder: 0,
    ),
    DefaultCategorySeed(
      id: restaurantsId,
      name: 'Restaurants',
      type: CategoryType.expense,
      icon: 'restaurants',
      color: '#F59E0B',
      sortOrder: 0,
      parentId: foodAndDiningId,
    ),
    DefaultCategorySeed(
      id: groceriesId,
      name: 'Groceries',
      type: CategoryType.expense,
      icon: 'groceries',
      color: '#F59E0B',
      sortOrder: 1,
      parentId: foodAndDiningId,
    ),
    DefaultCategorySeed(
      id: coffeeId,
      name: 'Coffee',
      type: CategoryType.expense,
      icon: 'coffee',
      color: '#F59E0B',
      sortOrder: 2,
      parentId: foodAndDiningId,
    ),
    // Expense — Transportation
    DefaultCategorySeed(
      id: transportationId,
      name: 'Transportation',
      type: CategoryType.expense,
      icon: 'car',
      color: '#0EA5E9',
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: fuelId,
      name: 'Fuel',
      type: CategoryType.expense,
      icon: 'fuel',
      color: '#0EA5E9',
      sortOrder: 0,
      parentId: transportationId,
    ),
    DefaultCategorySeed(
      id: publicTransportId,
      name: 'Public Transport',
      type: CategoryType.expense,
      icon: 'public_transport',
      color: '#0EA5E9',
      sortOrder: 1,
      parentId: transportationId,
    ),
    DefaultCategorySeed(
      id: taxiId,
      name: 'Taxi',
      type: CategoryType.expense,
      icon: 'taxi',
      color: '#0EA5E9',
      sortOrder: 2,
      parentId: transportationId,
    ),
    // Expense — remaining main categories.
    DefaultCategorySeed(
      id: shoppingId,
      name: 'Shopping',
      type: CategoryType.expense,
      icon: 'shopping',
      color: '#EC4899',
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: billsAndUtilitiesId,
      name: 'Bills & Utilities',
      type: CategoryType.expense,
      icon: 'bills',
      color: '#64748B',
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: healthcareId,
      name: 'Healthcare',
      type: CategoryType.expense,
      icon: 'health',
      color: '#EF4444',
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: educationId,
      name: 'Education',
      type: CategoryType.expense,
      icon: 'education',
      color: '#3B82F6',
      sortOrder: 5,
    ),
    DefaultCategorySeed(
      id: entertainmentId,
      name: 'Entertainment',
      type: CategoryType.expense,
      icon: 'entertainment',
      color: '#A855F7',
      sortOrder: 6,
    ),
    DefaultCategorySeed(
      id: travelId,
      name: 'Travel',
      type: CategoryType.expense,
      icon: 'travel',
      color: '#14B8A6',
      sortOrder: 7,
    ),
    DefaultCategorySeed(
      id: housingId,
      name: 'Housing',
      type: CategoryType.expense,
      icon: 'home',
      color: '#A1714F',
      sortOrder: 8,
    ),
    DefaultCategorySeed(
      id: personalCareId,
      name: 'Personal Care',
      type: CategoryType.expense,
      icon: 'personal_care',
      color: '#EC4899',
      sortOrder: 9,
    ),
    DefaultCategorySeed(
      id: otherExpensesId,
      name: 'Other Expenses',
      type: CategoryType.expense,
      icon: 'other',
      color: '#64748B',
      sortOrder: 10,
    ),
    // Income main categories.
    DefaultCategorySeed(
      id: salaryId,
      name: 'Salary',
      type: CategoryType.income,
      icon: 'salary',
      color: '#16A34A',
      sortOrder: 0,
    ),
    DefaultCategorySeed(
      id: businessId,
      name: 'Business',
      type: CategoryType.income,
      icon: 'business',
      color: '#0EA5E9',
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: freelanceId,
      name: 'Freelance',
      type: CategoryType.income,
      icon: 'freelance',
      color: '#14B8A6',
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: investmentId,
      name: 'Investment',
      type: CategoryType.income,
      icon: 'investment',
      color: '#6254E8',
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: rentalIncomeId,
      name: 'Rental Income',
      type: CategoryType.income,
      icon: 'rental',
      color: '#A1714F',
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: giftsId,
      name: 'Gifts',
      type: CategoryType.income,
      icon: 'gift',
      color: '#EC4899',
      sortOrder: 5,
    ),
    DefaultCategorySeed(
      id: otherIncomeId,
      name: 'Other Income',
      type: CategoryType.income,
      icon: 'other',
      color: '#64748B',
      sortOrder: 6,
    ),
  ];

  /// Inserts missing default rows without updating any existing row.
  ///
  /// Only called by the schema version 3 migration. If a default parent name
  /// already exists as a main category, its default subcategories are attached
  /// to that existing parent instead so upgrades never fail on user data.
  static Future<void> seed(DatabaseExecutor db) async {
    final now = AppClock.nowMs();
    final resolvedParentIds = <String, String>{};

    for (final item in all) {
      final existingById = await db.query(
        'categories',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [item.id],
        limit: 1,
      );
      if (existingById.isNotEmpty) {
        if (item.parentId == null) {
          resolvedParentIds[item.id] = item.id;
        }
        continue;
      }

      final parentId = item.parentId == null
          ? null
          : resolvedParentIds[item.parentId] ?? item.parentId;

      final conflicts = parentId == null
          ? await db.query(
              'categories',
              columns: ['id'],
              where:
                  'type = ? AND parent_id IS NULL '
                  'AND lower(trim(name)) = lower(?)',
              whereArgs: [item.type.dbValue, item.name.trim()],
              limit: 1,
            )
          : await db.query(
              'categories',
              columns: ['id'],
              where:
                  'type = ? AND parent_id = ? '
                  'AND lower(trim(name)) = lower(?)',
              whereArgs: [item.type.dbValue, parentId, item.name.trim()],
              limit: 1,
            );

      if (conflicts.isNotEmpty) {
        if (item.parentId == null) {
          resolvedParentIds[item.id] = conflicts.first['id'] as String;
        }
        continue;
      }

      await db.insert('categories', <String, Object?>{
        'id': item.id,
        'name': item.name,
        'type': item.type.dbValue,
        'icon': item.icon,
        'color': item.color,
        'description': null,
        'parent_id': parentId,
        'is_default': 1,
        'is_active': 1,
        'sort_order': item.sortOrder,
        'created_at': now,
        'updated_at': now,
      });
      if (item.parentId == null) {
        resolvedParentIds[item.id] = item.id;
      }
    }
  }
}
