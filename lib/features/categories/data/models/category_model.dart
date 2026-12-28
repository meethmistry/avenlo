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

const Object _unset = Object();

@immutable
class Category {
  static const int maxNameLength = 40;
  static const int maxDescriptionLength = 200;

  Category({
    String? id,
    required this.name,
    required this.type,
    this.icon,
    this.color,
    this.description,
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
    description: map['description'] as String?,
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
  final String? description;
  final String? parentId;
  final bool isDefault;
  final bool isActive;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;

  Category copyWith({
    String? id,
    String? name,
    CategoryType? type,
    Object? icon = _unset,
    Object? color = _unset,
    Object? description = _unset,
    Object? parentId = _unset,
    bool? isDefault,
    bool? isActive,
    int? sortOrder,
    int? createdAt,
    int? updatedAt,
  }) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    icon: identical(icon, _unset) ? this.icon : icon as String?,
    color: identical(color, _unset) ? this.color : color as String?,
    description: identical(description, _unset)
        ? this.description
        : description as String?,
    parentId: identical(parentId, _unset) ? this.parentId : parentId as String?,
    isDefault: isDefault ?? this.isDefault,
    isActive: isActive ?? this.isActive,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'type': type.dbValue,
    'icon': icon,
    'color': color,
    'description': description,
    'parent_id': parentId,
    'is_default': isDefault ? 1 : 0,
    'is_active': isActive ? 1 : 0,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}
