import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum CategoryType {
  income('income'),
  expense('expense');

  const CategoryType(this.dbValue);
  final String dbValue;

  static CategoryType fromDb(String value) =>
      CategoryType.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class Category {
  Category({
    String? id,
    required this.name,
    required this.type,
    this.icon,
    this.color,
    this.parentId,
    this.isDefault = false,
    this.isActive = true,
    this.sortOrder = 0,
    int? createdAt,
    int? updatedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory Category.fromMap(Map<String, Object?> map) => Category(
    id: map['id'] as String,
    name: map['name'] as String,
    type: CategoryType.fromDb(map['type'] as String),
    icon: map['icon'] as String?,
    color: map['color'] as String?,
    parentId: map['parent_id'] as String?,
    isDefault: (map['is_default'] as int) == 1,
    isActive: (map['is_active'] as int) == 1,
    sortOrder: map['sort_order'] as int,
    createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int,
  );

  final String id;
  final String name;
  final CategoryType type;
  final String? icon;
  final String? color;
  final String? parentId;
  final bool isDefault;
  final bool isActive;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'type': type.dbValue,
    'icon': icon,
    'color': color,
    'parent_id': parentId,
    'is_default': isDefault ? 1 : 0,
    'is_active': isActive ? 1 : 0,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}
